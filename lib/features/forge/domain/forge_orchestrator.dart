import 'dart:async';

import 'decklist_export.dart';
import 'game/game.dart';
import 'design_binding.dart';
import 'design_library.dart';
import 'language_binding.dart';
import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'output_path.dart';
import 'models/forge_failure.dart';
import 'models/pdf_document.dart';
import 'models/pdf_result.dart';
import 'models/resolved_card.dart';
import 'models/source_error.dart';
import 'models/upscale_job.dart';
import 'models/engine_status.dart';
import 'mpc/mpc_art.dart';
import 'mpc/mpc_binding.dart';
import 'pipeline/forge_event.dart';
import 'pipeline/forge_request.dart';
import 'ports/design_store.dart';
import 'ports/forge_pipeline.dart';
import 'ports/illustration_blender.dart';
import 'ports/image_cache.dart';
import 'ports/pdf_writer.dart';
import 'ports/text_writer.dart';
import 'ports/upscale_cache.dart';
import 'ports/upscale_runner.dart';
import 'ports/workspace.dart';
import 'image_cache_naming.dart';
import 'print_planner.dart';
import 'printed_sides.dart';
import 'token_pairer.dart';

/// Le pipeline, pur, sur ports : parse → résout → télécharge → upscale (un
/// appel pour tout le lot, échec en douceur) → met le PDF en page. Un `StreamController`
/// plutôt qu'un `async*` : l'annulation doit pouvoir tuer un processus en
/// cours, ce qu'un générateur suspendu sur un `await` ne peut pas faire.
class ForgeOrchestrator implements ForgePipeline {
  const ForgeOrchestrator({
    required this.game,
    required this.cache,
    required this.workspaces,
    required this.runner,
    required this.pdfWriter,
    required this.upscaleCache,
    required this.textWriter,
    this.blender,
    this.designs,
    this.blendConcurrency = 4,
  });

  /// Le jeu forgé (EN-006) : parser, résolveur, jetons, langues, format.
  final Game game;
  final ImageCache cache;
  final WorkspaceFactory workspaces;
  final UpscaleRunner runner;
  final PdfWriter pdfWriter;
  final UpscaleCache upscaleCache;
  final TextWriter textWriter;

  /// Mélange de l'illustration (FT-063) ; `null` : jamais de mélange (mobile).
  final IllustrationBlender? blender;

  /// Mes designs (FT-077) : images des lignes `[perso: <nom>]` ; `null` :
  /// les suffixes sont ignorés.
  final DesignStore? designs;

  /// Impressions localisées (FT-079) ; `null` : tout en anglais.
  /// Mélanges menés en parallèle (FT-069) ; le câblage suit les cœurs.
  final int blendConcurrency;

  @override
  Stream<ForgeEvent> run(ForgeRequest request) {
    final run = _Run(this, request);
    return run.stream;
  }
}

class _Run {
  _Run(this.o, this.request) {
    _controller = StreamController<ForgeEvent>(
      onListen: () => unawaited(_execute()),
      onCancel: _cancel,
    );
  }

  final ForgeOrchestrator o;
  final ForgeRequest request;

  /// FT-114 : le jeu choisi à l'accueil, sinon celui de l'orchestrateur.
  Game get game => request.game ?? o.game;
  late final StreamController<ForgeEvent> _controller;

  bool _cancelled = false;
  UpscaleProcess? _process;

  /// FT-082 : clé de cache d'une face d'une autre source que Scryfall
  /// (`<clé>@<source>`), pour le brut, l'upscale et le mélange.
  final Map<(CardKey, FaceSide), CardKey> _cacheKeys = {};

  /// EN-006 : préfixée par l'espace de noms du jeu (rien pour Magic).
  CardKey _cacheKey(CardKey key, FaceSide side) =>
      game.cacheKey(_cacheKeys[(key, side)] ?? key);
  Workspace? _workspace;

  /// FT-138 : les faces MPC et leur art ; jamais agrandies.
  Map<(CardKey, FaceSide), MpcArt> _mpc = const {};
  bool _fetchingMpc = false;

  Stream<ForgeEvent> get stream => _controller.stream;

  void _emit(ForgeEvent e) {
    if (!_cancelled && !_controller.isClosed) _controller.add(e);
  }

  Future<void> _cancel() async {
    _cancelled = true;
    if (_fetchingMpc) game.mpc?.images.abort();
    await _process?.kill();
  }

  Future<void> _execute() async {
    try {
      await _steps();
    } finally {
      await _workspace?.dispose();
      _workspace = null;
      if (!_controller.isClosed) await _controller.close();
    }
  }

  Future<void> _steps() async {
    // 1. Lecture de la decklist.
    final parsed = game.parser.parse(request.text);
    if (parsed.entries.isEmpty) {
      _emit(
        Failed(
          failure: NoCardRecognized(
            lineCount: parsed.entries.length + parsed.unrecognized.length,
          ),
        ),
      );
      return;
    }
    _emit(
      ParseCompleted(
        lineCount: parsed.entries.length,
        cardCount: parsed.entries.fold(0, (sum, e) => sum + e.qty),
        unrecognized: parsed.unrecognized,
      ),
    );

    // 2. Résolution.
    final ResolveResult result;
    try {
      result = await game.resolver.resolve(
        parsed.entries,
        onProgress: (u, i, n) => _emit(
          ResolveProgress(uniqueCount: u, batchIndex: i, batchCount: n),
        ),
      );
    } on SourceError catch (e) {
      _emit(Failed(failure: _mapError(e)));
      return;
    }
    if (_cancelled) return;

    // 2 bis. Jetons (FT-021) : sans section `// Jetons`, ce que les cartes
    // créent est ajouté, un exemplaire chacun, après les cartes.
    final entries = List.of(parsed.entries);
    final resolved = Map.of(result.resolved);
    var tokenCount = 0;
    final tokenSupport = game.tokens;
    if (tokenSupport != null && !parsed.hasTokenSection) {
      final parts = tokenSupport.detector.detect(resolved.values);
      if (parts.isNotEmpty) {
        final List<ResolvedCard> tokens;
        try {
          tokens = await tokenSupport.resolver.resolve(
            parts,
            excludeIdentities: {for (final c in resolved.values) ?c.identity},
          );
        } on SourceError catch (e) {
          if (_cancelled) return;
          _emit(Failed(failure: _mapError(e)));
          return;
        }
        if (_cancelled) return;
        // FT-023 : recto-verso automatique — un jeton par face, jamais deux
        // jetons d'une même carte créatrice dos à dos.
        final creators = tokenSupport.detector.creators(resolved.values);
        final added = <CardKey, ResolvedCard>{};
        for (final token in tokens) {
          if (token.set == null || token.number == null) continue;
          if (resolved.containsKey(token.key) || added.containsKey(token.key)) {
            continue;
          }
          added[token.key] = token;
        }
        final pairings = pairTokens([
          for (final t in added.values)
            PairableToken(
              key: t.key,
              qty: 1,
              kind: t.kind,
              dfc: t.faces.length > 1,
              creators: creators[t.name] ?? const {},
            ),
        ]);
        resolved.addAll(added);
        tokenCount = added.length;
        for (final p in pairings) {
          final front = added[p.front]!;
          final back = p.back == null ? null : added[p.back!]!;
          entries.add(
            DeckEntry(
              qty: p.qty,
              name: front.name,
              setCode: front.set!.toLowerCase(),
              number: front.number!,
              section: DeckSection.tokens,
              back: back == null
                  ? null
                  : CardRef(
                      name: back.name,
                      setCode: back.set!.toLowerCase(),
                      number: back.number!,
                    ),
            ),
          );
        }
      }
    }
    // 2 ter. Mes designs (FT-077) : les lignes `[perso: <nom>]` prennent les
    // images du design ; une impression que plus aucune ligne ne vise n'est
    // pas téléchargée.
    // 2 ter. Langue (FT-079) : chaque ligne dans sa langue voulue, repli
    // anglais signalé.
    var languageFallbacks = const <LanguageFallback>[];
    var rebound = false;
    final localizer = game.localizer;
    final preferred = request.settings.preferredLanguage;
    if (localizer != null &&
        wantedLocalizations(
          entries,
          resolved,
          preferred: preferred,
        ).isNotEmpty) {
      final LanguageBinding binding;
      try {
        binding = await localizer.localize(
          entries,
          resolved,
          preferred: preferred,
        );
      } on SourceError catch (e) {
        if (_cancelled) return;
        _emit(Failed(failure: _mapError(e)));
        return;
      }
      if (_cancelled) return;
      entries
        ..clear()
        ..addAll(binding.entries);
      resolved
        ..clear()
        ..addAll(binding.resolved);
      languageFallbacks = binding.fallbacks;
      rebound = true;
    }

    var missingDesigns = const <MissingDesign>[];
    final store = o.designs;
    // FT-113 : le dos d'une paire de jetons peut porter seul un design.
    if (store != null &&
        entries.any((e) => e.design != null || e.back?.design != null)) {
      final binding = bindDesigns(
        entries,
        resolved,
        DesignLibrary(await store.load()),
      );
      if (_cancelled) return;
      entries
        ..clear()
        ..addAll(binding.entries);
      resolved
        ..clear()
        ..addAll(binding.resolved);
      missingDesigns = binding.missing;
      rebound = true;
    }
    // FT-138 : les lignes `[mpc: …]`, après la langue et Mes designs.
    var bases = const <CardKey, CardKey>{};
    if (game.mpc != null &&
        entries.any(
          (e) => e.mpc != null || e.mpcBack != null || e.back?.mpc != null,
        )) {
      final binding = bindMpc(entries, resolved);
      entries
        ..clear()
        ..addAll(binding.entries);
      resolved
        ..clear()
        ..addAll(binding.resolved);
      _mpc = binding.arts;
      bases = binding.bases;
      languageFallbacks = visibleFallbacks(
        languageFallbacks,
        binding,
        preferred: preferred,
      );
      rebound = true;
    }
    // Une impression que plus aucune ligne ne vise n'est pas téléchargée.
    if (rebound) {
      final used = {
        for (final e in entries) ...[e.key, ?e.backKey],
      };
      resolved.removeWhere((key, _) => !used.contains(key));
    }
    _emit(
      ResolveCompleted(
        notFound: result.notFound,
        tokenCount: tokenCount,
        missingDesigns: missingDesigns,
        languageFallbacks: languageFallbacks,
        found: resolved.length,
        mpcUnavailable: game.mpc == null
            ? unavailableMpc(entries, resolved).length
            : 0,
      ),
    );

    // 3. Téléchargement (cache d'abord).
    // FT-139 (Q7) : seulement les faces que le PDF imprime.
    final printed = printedFaces(
      entries,
      resolved,
      request.settings.print.twoSided,
    );
    final faces = [
      for (final card in resolved.values)
        for (final face in card.faces)
          if (printed.contains((card.key, face.side))) (card.key, face),
    ];
    // FT-096 : la grille de l'écran En cours, une image par face.
    _emit(
      DownloadStarted(
        names: [for (final (key, _) in faces) resolved[key]!.name],
      ),
    );
    final raw = <(CardKey, FaceSide), String>{};
    var done = 0;
    var hits = 0;
    for (final (key, face) in faces) {
      if (_cancelled) return;
      // FT-077 : une image de Mes designs est déjà sur le disque.
      if (face.imageUrl.isScheme('file')) {
        final path = face.imageUrl.toFilePath();
        raw[(key, face.side)] = path;
        done++;
        _emit(
          DownloadProgress(
            done: done,
            total: faces.length,
            cacheHits: hits,
            path: path,
          ),
        );
        continue;
      }
      final art = _mpc[(key, face.side)];
      // FT-138 : la face restée chez Scryfall d'une carte MPC garde les
      // caches de son impression.
      final base = bases[key] ?? key;
      final source = face.source;
      if (source != null || base != key) {
        _cacheKeys[(key, face.side)] = source == null
            ? base
            : CardKey('${base.value}@$source');
      }
      final String path;
      try {
        _fetchingMpc = art != null;
        final image = art != null
            ? await game.mpc!.images.fetch(art)
            : await o.cache.fetch(_cacheKey(key, face.side), face);
        if (image.fromCache) hits++;
        path = image.path;
        raw[(key, face.side)] = path;
      } on SourceError catch (e) {
        final card = resolved[key]!;
        _emit(
          Failed(
            failure: art == null
                ? _mapError(e)
                : MpcImageFailed(
                    card: card.details.titleOf(face.side, fallback: card.name),
                    creator: art.creator,
                  ),
          ),
        );
        return;
      } finally {
        _fetchingMpc = false;
      }
      if (_cancelled) return;
      done++;
      _emit(
        DownloadProgress(
          done: done,
          total: faces.length,
          cacheHits: hits,
          path: path,
        ),
      );
    }

    // 4. Upscale, puis mélange de l'illustration (FT-063).
    final upscaled = await _upscale(raw);
    if (_cancelled || upscaled == null) return;
    final images = await _blend(raw, upscaled, resolved);
    if (_cancelled) return;

    // 5. Decklist imprimée (FT-019), puis le PDF, seule sortie (FT-095).
    if (!await _decklist(entries, resolved)) return;
    await _pdf(entries, resolved, images);
  }

  /// `<base>.decklist.txt` : les cartes imprimées, impressions définitives.
  /// Faux si le run doit s'arrêter (échec émis).
  Future<bool> _decklist(
    List<DeckEntry> entries,
    Map<CardKey, ResolvedCard> resolved,
  ) async {
    // FT-138 : sans catalogue, l'impression s'imprime mais la decklist garde
    // ses arts MPC, chacun sur sa ligne.
    final written = game.mpc == null ? bindMpc(entries, resolved) : null;
    final text = printedDecklist(
      written?.entries ?? entries,
      written?.resolved ?? resolved,
      parser: game.parser,
    );
    if (text.isEmpty) return true;
    final path = _join(
      request.settings.outputDir,
      '${request.baseName}.decklist.txt',
    );
    try {
      await o.textWriter.write(path, text);
    } on Exception catch (e) {
      if (_cancelled) return false;
      _emit(
        Failed(
          failure: OutputWriteFailed(path: path, reason: '$e'),
        ),
      );
      return false;
    }
    return !_cancelled;
  }

  Future<void> _pdf(
    List<DeckEntry> entries,
    Map<CardKey, ResolvedCard> resolved,
    Map<(CardKey, FaceSide), String> images,
  ) async {
    _emit(const PdfStarted());
    final plan = PrintPlanner(format: game.format, texts: request.sheetTexts)
        .plan(
          entries: entries,
          resolved: resolved,
          images: images,
          settings: request.settings.print,
        );
    // FT-054 : un fichier par section du plan — le recto-verso et le recto
    // s'impriment en deux travaux, donc en deux fichiers.
    final documents = plan.documents;
    if (plan.pages.isEmpty) {
      // Rien à imprimer : pas de fichier (un PDF vide n'imprime rien).
      _emit(
        PdfCompleted(
          documents: [
            PdfResult(
              path: _pdfPath(documents.single.kind),
              pageCount: 0,
              bytes: 0,
              duplexPages: 0,
              plan: plan,
            ),
          ],
          fill: plan.fill,
        ),
      );
      return;
    }
    // Progression continue d'un fichier à l'autre : le total est celui du run.
    final total = documents.fold(0, (n, d) => n + d.plan.uniqueImageCount);
    var offset = 0;
    final written = <PdfResult>[];
    for (final document in documents) {
      final pdfPath = _pdfPath(document.kind);
      final start = offset;
      try {
        final pdf = await o.pdfWriter.write(
          pdfPath: pdfPath,
          plan: document.plan,
          onProgress: (done, _) =>
              _emit(PdfProgress(done: start + done, total: total)),
        );
        written.add(
          PdfResult(
            path: pdf.path,
            pageCount: pdf.pageCount,
            bytes: pdf.bytes,
            duplexPages: pdf.duplexPages,
            kind: document.kind,
            plan: document.plan,
          ),
        );
      } on Exception catch (e) {
        if (_cancelled) return;
        _emit(
          Failed(
            failure: OutputWriteFailed(path: pdfPath, reason: '$e'),
          ),
        );
        return;
      }
      if (_cancelled) return;
      offset += document.plan.uniqueImageCount;
    }
    _emit(PdfCompleted(documents: written, fill: plan.fill));
  }

  /// `<dossier>/<base><suffixe>.pdf` (FT-054).
  String _pdfPath(PdfDocumentKind kind) => _join(
    request.settings.outputDir,
    '${request.baseName}${kind.fileSuffix}.pdf',
  );

  /// Rend les images de sortie (upscalées ou brutes), ou `null` si annulé.
  /// FT-018 : les images déjà dans le cache d'upscale sont reprises telles
  /// quelles ; seules les manquantes passent par le moteur, puis sont
  /// déposées dans le cache.
  Future<Map<(CardKey, FaceSide), String>?> _upscale(
    Map<(CardKey, FaceSide), String> raw,
  ) async {
    final engine = request.engine;
    final model = request.settings.model;
    final scale = request.settings.scale;
    final usable =
        engine is EngineReady && !request.settings.skipUpscale && model != null;
    if (!usable) {
      // FT-043 : un choix délibéré prime sur une éventuelle indisponibilité.
      final reason = request.settings.skipUpscale
          ? UpscaleSkipReason.skippedByUser
          : UpscaleSkipReason.notInstalled;
      _emit(UpscaleSkipped(reason: reason));
      return raw;
    }
    // FT-138 : une image MPC est déjà en haute définition.
    final kept = {
      for (final MapEntry(key: face, value: path) in raw.entries)
        if (_mpc.containsKey(face)) face: path,
    };
    if (kept.length == raw.length) {
      // Rien à traiter : trivialement terminé, sans lancer le binaire.
      _emit(const UpscaleCompleted());
      return raw;
    }

    final cached = <(CardKey, FaceSide), String>{};
    final missing = <(CardKey, FaceSide), String>{};
    for (final MapEntry(key: (key, side), value: path) in raw.entries) {
      if (kept.containsKey((key, side))) continue;
      final hit = await o.upscaleCache.lookup(
        _cacheKey(key, side),
        side,
        engine: engine.version,
        model: model,
        scale: scale,
      );
      if (_cancelled) return null;
      if (hit != null) {
        cached[(key, side)] = hit;
      } else {
        missing[(key, side)] = path;
      }
    }
    // FT-096 : l'index d'une image est son rang de téléchargement.
    final order = raw.keys.toList();
    final ready = {
      for (final face in cached.keys.followedBy(kept.keys)) order.indexOf(face),
    };
    _emit(
      UpscaleStarted(
        model: model,
        scale: scale,
        reused: cached.length,
        ready: ready,
      ),
    );
    if (missing.isEmpty) {
      _emit(const UpscaleCompleted());
      return {...kept, ...cached};
    }

    final ws = _workspace = await o.workspaces.create();
    if (_cancelled) return null;
    for (final MapEntry(key: (key, side), value: path) in missing.entries) {
      await ws.copyIn(path, cacheFileName(_cacheKey(key, side), side));
      if (_cancelled) return null;
    }

    final process = _process = await o.runner.start(
      UpscaleJob(
        binaryPath: engine.binaryPath,
        modelsDir: engine.modelsDir,
        model: model,
        scale: scale,
        inputDir: ws.rawDir,
        outputDir: ws.upscaledDir,
      ),
    );
    if (_cancelled) {
      await process.kill();
      return null;
    }
    final total = missing.length;
    // FT-096 : le moteur ne nomme pas l'image qu'il finit. Les sorties se
    // relèvent sur le disque, tant qu'il en manque pour les images comptées.
    final pending = {
      for (final (key, side) in missing.keys)
        order.indexOf((key, side)): ws.upscaledPath(
          cacheFileName(_cacheKey(key, side), side),
        ),
    };
    var scanning = false;
    Future<void> scan() async {
      if (scanning) return;
      scanning = true;
      try {
        var found = false;
        for (final MapEntry(key: index, value: out)
            in pending.entries.toList()) {
          final exists = await ws.exists(out);
          if (_cancelled || _process != process) return;
          if (!exists) continue;
          pending.remove(index);
          ready.add(index);
          found = true;
        }
        if (found) _emit(UpscaleImagesReady(indexes: {...ready}));
      } finally {
        scanning = false;
      }
    }

    final ticks = process.progress.listen((t) {
      _emit(UpscaleProgress(done: t.done, total: total, fraction: t.fraction));
      if (total - pending.length < t.done) unawaited(scan());
    });
    final outcome = await process.done;
    await ticks.cancel();
    _process = null;
    if (_cancelled || outcome is UpscaleKilled) return null;

    if (outcome is UpscaleFailed) {
      _emit(const UpscaleSkipped(reason: UpscaleSkipReason.failed));
      return raw;
    }

    // Chaque image manquante doit avoir sa sortie ; sinon repli sur les
    // brutes pour toutes (pas de mélange de résolutions).
    final upscaled = <(CardKey, FaceSide), String>{};
    for (final (key, side) in missing.keys) {
      final out = ws.upscaledPath(cacheFileName(_cacheKey(key, side), side));
      if (!await ws.exists(out)) {
        _emit(const UpscaleSkipped(reason: UpscaleSkipReason.failed));
        return raw;
      }
      upscaled[(key, side)] = await o.upscaleCache.store(
        _cacheKey(key, side),
        side,
        engine: engine.version,
        model: model,
        scale: scale,
        sourcePath: out,
      );
      if (_cancelled) return null;
    }
    _emit(const UpscaleCompleted());
    return {...kept, ...cached, ...upscaled};
  }

  /// FT-063 : sous 100 %, l'illustration de chaque face au cadre reconnu
  /// mêle l'originale et l'upscalée ; les autres faces, et toute face dont
  /// le mélange échoue, gardent l'upscalée. Rien quand l'upscale n'a pas
  /// servi (images brutes rendues).
  Future<Map<(CardKey, FaceSide), String>> _blend(
    Map<(CardKey, FaceSide), String> raw,
    Map<(CardKey, FaceSide), String> upscaled,
    Map<CardKey, ResolvedCard> resolved,
  ) async {
    final blender = o.blender;
    final settings = request.settings;
    final engine = request.engine;
    final model = settings.model;
    final percent = settings.illustrationUpscale;
    if (blender == null ||
        percent >= 100 ||
        engine is! EngineReady ||
        model == null) {
      return upscaled;
    }
    final out = {...upscaled};
    final jobs = [
      for (final MapEntry(key: (key, side), value: path) in upscaled.entries)
        if (path != raw[(key, side)] && resolved[key]?.illustration != null)
          (key, side, path, resolved[key]!.illustration!),
    ];
    if (jobs.isEmpty) return out;
    // FT-069 : progression visible, file partagée par N travailleurs.
    var done = 0;
    _emit(BlendProgress(done: 0, total: jobs.length, percent: percent));
    var next = 0;
    Future<void> worker() async {
      while (next < jobs.length && !_cancelled) {
        final (key, side, path, box) = jobs[next++];
        try {
          out[(key, side)] = await blender.blend(
            key: _cacheKey(key, side),
            side: side,
            rawPath: raw[(key, side)]!,
            upscaledPath: path,
            box: box,
            percent: percent,
            engine: engine.version,
            model: model,
            scale: settings.scale,
          );
        } on Object {
          // Upscale complet pour cette face : le run continue.
        }
        if (_cancelled) return;
        done++;
        _emit(BlendProgress(done: done, total: jobs.length, percent: percent));
      }
    }

    await Future.wait([
      for (var w = 0; w < o.blendConcurrency.clamp(1, jobs.length); w++)
        worker(),
    ]);
    return out;
  }

  ForgeFailure _mapError(SourceError e) => switch (e) {
    SourceNetworkError(:final attempts, :final timeoutSeconds) =>
      SourceUnreachable(
        attempts: attempts,
        timeoutSeconds: timeoutSeconds,
        source: game.sourceName,
        host: game.sourceHost,
      ),
    // 4xx = corps malformé = bug : même carte d'erreur (dette FT-003).
    SourceRejected() => SourceUnreachable(
      attempts: 1,
      timeoutSeconds: 30,
      source: game.sourceName,
      host: game.sourceHost,
    ),
  };

  /// Jointure sans `dart:io`, partagée avec le Cubit (FT-057).
  static String _join(String dir, String file) => joinOutputPath(dir, file);
}
