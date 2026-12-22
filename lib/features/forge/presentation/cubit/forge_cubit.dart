import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/art_filters.dart';
import '../../domain/card_split.dart';
import '../../domain/copy_slots.dart';
import '../../domain/crop_frame.dart';
import '../../domain/design_binding.dart';
import '../../domain/design_library.dart';
import '../../domain/language_binding.dart';
import '../../domain/ports/scan_source.dart';
import '../../domain/print_languages.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/display_language.dart';
import '../../domain/models/design.dart';
import '../../domain/color_correction.dart';
import '../../domain/game/deck_normalizer.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_catalog.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/card_localizer.dart';
import '../../domain/models/related_part.dart';
import '../../domain/decklist_rewriter.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/models/render_sample.dart';
import '../../domain/output_path.dart';
import '../../domain/print_planner.dart';
import '../../domain/sample_upscaler.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/models/source_error.dart';
import '../../domain/models/engine_status.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/deck_archive/deck_archive.dart';
import '../../domain/deck_archive/deck_import.dart';
import '../../domain/ports/deck_transfer.dart';
import '../../domain/ports/design_store.dart';
import '../../domain/ports/settings_store.dart';
import '../../domain/ports/back_image_store.dart';
import '../../domain/ports/cache_inspector.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/file_revealer.dart';
import '../../domain/ports/forge_pipeline.dart';
import '../../domain/ports/illustration_blender.dart';
import '../../domain/ports/image_cache.dart';
import '../../domain/ports/pdf_writer.dart';
import '../../domain/ports/pickers.dart';
import '../../domain/ports/printings_gateway.dart';
import '../../domain/ports/sharer.dart';
import '../../domain/ports/engine_locator.dart';
import '../../domain/token_pairer.dart';
import '../../domain/token_section.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../l10n/app_strings_fr.dart';
import '../formats.dart';
import 'forge_state.dart';

/// Modèles retenus par défaut, dans l'ordre de préférence, s'ils sont
/// Modèle retenu par défaut s'il est proposé par le moteur (FT-031).
const String _preferredModel = 'realesrgan-x4plus';

/// Pilote l'écran unique. Délègue tout le travail aux ports ; ne contient
/// aucune règle de pipeline — il **projette** les `ForgeEvent` en état UI.
class ForgeCubit extends Cubit<ForgeState> {
  /// FT-130 : textes des détails d'étape (« 19 lignes, 23 cartes »), dans
  /// la langue affichée ; la racine de l'app la pose, français par défaut.
  AppStrings strings = const AppStringsFr();

  ForgeCubit({
    required this._pipeline,
    required this._engineLocator,
    required this._cacheInspector,
    required this._fileRevealer,
    required this._decklistPicker,
    required this._pathPicker,
    required this._game,
    this._games,
    required this._backImageStore,
    required this._pdfWriter,
    required this._imageCache,
    required this._sampleUpscaler,
    required ForgeSettings initialSettings,
    this._sharer,
    this._illustrationBlender,
    this._designStore,
    this._settingsStore,
    this._now = DateTime.now,
    this._deckCodec,
    this._deckSaver,
    this._appVersion = '',
  }) : super(
         ForgeState(
           settings: initialSettings,
           deckTransfer: _deckCodec != null && _deckSaver != null,
         ),
       );

  /// FT-121 : écriture / lecture d'un deck en ZIP ; `null` : pas d'export
  /// ni d'import (mobile, anciens tests).
  final DeckArchiveCodec? _deckCodec;

  /// FT-121 : enregistrement (desktop) ou téléchargement (web).
  final DeckFileSaver? _deckSaver;

  /// FT-121 : version de l'app écrite dans le manifeste.
  final String _appVersion;

  /// Horloge du temps restant (FT-109), injectable pour les tests.
  final DateTime Function() _now;

  /// FT-109 : début de la phase estimée (premier événement d'upscale ou de
  /// mélange) ; [_etaBlend] dit laquelle.
  DateTime? _etaStart;
  bool _etaBlend = false;

  /// FT-109 : temps restant par moyenne cumulée depuis [_etaStart] ;
  /// « Estimation… » tant que moins de 2 images sont faites et que 20 s ne
  /// sont pas passées.
  StepEta _eta({
    required bool blend,
    required int done,
    required double work,
    required int total,
  }) {
    final t = _now();
    if (_etaStart == null || _etaBlend != blend) {
      _etaStart = t;
      _etaBlend = blend;
    }
    final elapsed = t.difference(_etaStart!);
    if ((done < 2 && elapsed < const Duration(seconds: 20)) ||
        work <= 0 ||
        elapsed <= Duration.zero) {
      return const StepEta();
    }
    final left = (total - work).clamp(0, total) * elapsed.inMicroseconds / work;
    return StepEta(Duration(microseconds: left.round()));
  }

  /// Le jeu forgé (EN-006) : résolveur, impressions, jetons, langues,
  /// format. Le Cubit ne connaît que cette interface. FT-114 : il change
  /// avec le sélecteur de l'accueil ([selectGame]).
  Game _game;

  /// Les jeux du sélecteur (FT-114) ; `null` : le seul [_game].
  final GameCatalog? _games;

  Game get game => _game;

  /// Jeux proposés par le sélecteur, dans l'ordre de [GameId].
  List<GameId> get games => _games?.available ?? [_game.id];

  /// Le parseur de chaque jeu (FT-114 AC-7, liste d'un autre jeu).
  Map<GameId, DeckParser> get parsers => {
    for (final id in games)
      id: id == _game.id ? _game.parser : _games!.of(id).parser,
  };

  /// Passe au jeu [id] s'il est au catalogue ; faux sinon.
  bool _switchTo(GameId id) {
    if (id == _game.id) return true;
    final catalog = _games;
    if (catalog == null || !catalog.available.contains(id)) return false;
    _game = catalog.of(id);
    _lastResolve = null;
    return true;
  }

  /// Le sélecteur de l'accueil (FT-114), au Repos ou en Erreur seulement : le
  /// texte collé est gardé, l'erreur refermée, le choix enregistré avec les
  /// réglages.
  void selectGame(GameId id) {
    if (state.phase != ForgePhase.idle && state.phase != ForgePhase.failed) {
      return;
    }
    if (id == _game.id || !_switchTo(id)) return;
    // FT-118 : le nouveau jeu lit le texte gardé (un `.ydk` déposé en Magic
    // est converti en passant à Yu-Gi-Oh!).
    final text = state.input.text;
    final read = text == null ? null : _normalized(text);
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        failure: null,
        preview: null,
        input: read == text ? null : _inputWithText(state.input, read!),
        settings: state.settings.copyWith(game: id),
      ),
    );
    unawaited(_refreshOfficialBack());
  }

  /// FT-114 AC-9 : le dos « Officiel » choisi suit le jeu.
  Future<void> _refreshOfficialBack() async {
    if (state.settings.print.backPreset != BackPreset.classic) return;
    final game = _game.id;
    // EN-007 : pas de dos Officiel dans ce jeu ; le choix reste, sans image,
    // et revient avec un jeu qui en a un.
    if (!BackPreset.classic.availableFor(game)) {
      _setPrint(state.settings.print.copyWith(backImagePath: null));
      return;
    }
    final String path;
    try {
      path = await _backImageStore.materialize(BackPreset.classic, game: game);
    } on Object {
      return;
    }
    if (isClosed ||
        _game.id != game ||
        state.settings.print.backPreset != BackPreset.classic) {
      return;
    }
    _setPrint(state.settings.print.copyWith(backImagePath: path));
  }

  /// « Compris » de la bulle « Nouveau : Pokémon » (FT-114, une seule fois).
  void dismissGameIntro() => emit(
    state.copyWith(settings: state.settings.copyWith(gameIntroSeen: true)),
  );

  CardResolver get _cardResolver => _game.resolver;
  PrintingsGateway get _printingsGateway => _game.printings;
  DeckParser get _parser => _game.parser;

  /// Impressions localisées (FT-079) ; `null` : l'Aperçu reste en anglais.
  CardLocalizer? get _languageLocalizer => _game.localizer;

  /// Dernière résolution anglaise de l'Aperçu (FT-079) : le changement de
  /// langue préférée la réutilise sans refaire `/cards/collection`.
  ResolveResult? _lastResolve;

  /// Réglages persistés (EN-004) ; `null` : rien n'est enregistré.
  final SettingsStore? _settingsStore;

  /// Écrit les réglages à chaque changement (EN-004), sans jamais échouer.
  @override
  void onChange(Change<ForgeState> change) {
    super.onChange(change);
    final store = _settingsStore;
    final next = change.nextState.settings;
    if (store == null || next == change.currentState.settings) return;
    unawaited(store.save(next).catchError((Object _) {}));
  }

  /// Mes designs (FT-077) ; `null` : pas de bibliothèque (tests anciens).
  final DesignStore? _designStore;

  /// Feuille de partage (EN-001, mobile) ; `null` sur desktop.
  final Sharer? _sharer;

  final ForgePipeline _pipeline;
  final EngineLocator _engineLocator;
  final CacheInspector _cacheInspector;
  final FileRevealer _fileRevealer;
  final DecklistPicker _decklistPicker;
  final PathPicker _pathPicker;
  final BackImageStore _backImageStore;

  /// FT-057 : la planche de calibrage ne passe pas par le pipeline — pas de
  /// decklist, pas de réseau, pas d'image. Le Cubit l'écrit lui-même.
  final PdfWriter _pdfWriter;

  /// FT-060 : image brute de la carte d'exemple, pour la planche couleur.
  final ImageCache _imageCache;

  /// FT-061 : upscales ×2 et ×4 de la carte d'exemple (planche 3 × 3).
  final SampleUpscaler _sampleUpscaler;

  /// FT-063 : mélange de l'illustration de la carte d'exemple (planche).
  final IllustrationBlender? _illustrationBlender;

  StreamSubscription<ForgeEvent>? _run;

  /// Sorties encore attendues du run en cours (FT-011).
  /// Decklist dont la carte d'exemple est chargée ou en cours (FT-060).
  DecklistInput? _sampleInput;

  /// FT-060 : toute nouvelle decklist oublie la carte d'exemple de l'ancienne.
  @override
  void emit(ForgeState state) {
    if (state.input != this.state.input &&
        state.renderSample is! RenderSampleNone) {
      _sampleInput = null;
      state = state.copyWith(renderSample: const RenderSampleNone());
    }
    super.emit(_withZoomKept(state));
  }

  /// FT-084 : la vue grande carte et les tuiles retournées ne survivent pas
  /// à la disparition de leur carte (nouvelle impression, langue, fusion).
  static ForgeState _withZoomKept(ForgeState state) {
    final p = state.preview;
    if (p == null || (p.zoom == null && p.flipped.isEmpty)) return state;
    final flippable = {
      for (final c in p.cards)
        if (c.dfc && c.backThumbnailUrl != null) c.key,
    };
    final flipped = p.flipped.intersection(flippable);
    final z = p.zoom;
    final keep = switch (z?.mode) {
      null => true,
      ZoomMode.cards => p.zoomStops.contains(z!.card),
      ZoomMode.printings => p.open == z!.card && p.zoomVariant != null,
    };
    if (keep && flipped.length == p.flipped.length) return state;
    return state.copyWith(
      preview: p.copyWith(flipped: flipped, zoom: keep ? z : null),
    );
  }

  /// Détection du moteur d'upscale + état du cache.
  Future<void> start() async {
    // EN-004 : les réglages du lancement précédent, avant le moteur (le
    // modèle enregistré est validé contre lui).
    final saved = await _loadSettings();
    if (isClosed) return;
    if (saved != null) emit(state.copyWith(settings: saved));
    // FT-114 : le jeu enregistré, s'il est dans cette build ; sinon le jeu
    // construit (Magic).
    if (!_switchTo(state.settings.game)) {
      emit(state.copyWith(settings: state.settings.copyWith(game: _game.id)));
    }
    final engine = await _engineLocator.detect();
    final cache = await _cacheInspector.stats();
    if (isClosed) return;
    emit(
      state.copyWith(
        engine: engine,
        cache: cache,
        settings: state.settings.copyWith(model: _defaultModel(engine)),
      ),
    );
  }

  Future<ForgeSettings?> _loadSettings() async {
    final store = _settingsStore;
    if (store == null) return null;
    final ForgeSettings? loaded;
    try {
      loaded = await store.load(initial: state.settings);
    } on Object {
      return null;
    }
    if (loaded == null) return null;
    var saved = loaded;
    // Un dos intégré est recopié : le cache a pu être vidé entre-temps.
    if (saved.print.backPreset case final preset?) {
      try {
        final game = _games?.available.contains(saved.game) ?? false
            ? saved.game
            : _game.id;
        final path = preset.availableFor(game)
            ? await _backImageStore.materialize(preset, game: game)
            : null;
        saved = saved.copyWith(
          print: saved.print.copyWith(backImagePath: path),
        );
      } on Object {
        saved = saved.copyWith(
          print: saved.print.copyWith(backImagePath: null, backPreset: null),
        );
      }
    }
    return saved;
  }

  String? _defaultModel(EngineStatus status) {
    if (status is! EngineReady) return null;
    final current = state.settings.model;
    if (current != null && status.models.contains(current)) return current;
    for (final preferred in const [_preferredModel]) {
      if (status.models.contains(preferred)) return preferred;
    }
    return status.models.firstOrNull;
  }

  // --- Saisie -------------------------------------------------------------

  /// FT-105 (retour de Matéo) : image de la première impression de chaque
  /// nom, celle que l'Aperçu prend pour une ligne sans extension. Un nom
  /// introuvable ou un échec réseau ne donne rien.
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async {
    final entries = [for (final n in names) DeckEntry(qty: 1, name: n)];
    if (entries.isEmpty) return const {};
    try {
      final result = await _cardResolver.resolve(entries);
      return {
        for (final e in entries) e.name: ?result.resolved[e.key]?.thumbnailUrl,
      };
    } on Object {
      return const {};
    }
  }

  /// Toucher la decklist après une erreur la referme (FIX FT-112) : retour
  /// au Repos, « Changer les artworks » revient. Sans cela, la carte
  /// d'erreur restait et « Modifier la decklist » ne faisait que placer le
  /// curseur.
  void pasteText(String text) {
    text = _normalized(text);
    emit(
      _leavingFailure(
        state.copyWith(
          input: text.trim().isEmpty
              ? const NoDecklist()
              : PastedDecklist(text),
        ),
      ),
    );
  }

  void loadFile({required String name, required String text}) {
    // FT-118 : un fichier déposé garde son BOM ; il n'est pas du texte.
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    emit(
      _leavingFailure(
        state.copyWith(
          input: FileDecklist(name: name, text: _normalized(text)),
        ),
      ),
    );
  }

  /// FT-118 : le texte tel que le jeu courant le lit. Un jeu dont le parseur
  /// est aussi un [DeckNormalizer] convertit ses fichiers de deck (`.ydk`,
  /// `ydke://`) en lignes ; les autres ne touchent à rien.
  String _normalized(String text) => switch (_parser) {
    final DeckNormalizer normalizer => normalizer.normalize(text),
    _ => text,
  };

  /// « Modifier la decklist » de la carte d'erreur (FIX FT-112) : retour au
  /// Repos. Après « Aucune carte reconnue » (decklist d'un autre jeu,
  /// texte sans carte), le champ est vidé ; après une autre erreur, la
  /// decklist est gardée.
  void editAfterFailure() {
    if (state.phase != ForgePhase.failed) return;
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        failure: null,
        input: state.failure is NoCardRecognized ? const NoDecklist() : null,
      ),
    );
  }

  /// FT-121 : une erreur d'import se referme aussi.
  static ForgeState _leavingFailure(ForgeState s) {
    final t = s.deckImport is DeckImportFailed
        ? s.copyWith(deckImport: null)
        : s;
    return t.phase == ForgePhase.failed
        ? t.copyWith(phase: ForgePhase.idle, failure: null)
        : t;
  }

  /// FT-121 : [archives] (desktop, web large) accepte aussi un deck `.zip`.
  Future<void> pickFile({bool archives = false}) async {
    final picked = archives
        ? await _decklistPicker.pick(archives: true)
        : await _decklistPicker.pick();
    if (picked == null || isClosed) return;
    if (picked.archive case final bytes?) {
      return loadArchive(name: picked.name, bytes: bytes);
    }
    loadFile(name: picked.name, text: picked.text);
  }

  void setScale(Scale scale) =>
      emit(state.copyWith(settings: state.settings.copyWith(scale: scale)));

  /// FT-063 : upscale de l'illustration, borné à 0–100 et arrondi au pas.
  void setIllustrationUpscale(int percent) {
    const step = ForgeSettings.illustrationStep;
    final value = ((percent / step).round() * step).clamp(0, 100);
    emit(
      state.copyWith(
        settings: state.settings.copyWith(illustrationUpscale: value),
      ),
    );
  }

  /// FT-043 : réglage bidirectionnel, exposé dans Réglages → Installation.
  void setSkipUpscale(bool value) => emit(
    state.copyWith(settings: state.settings.copyWith(skipUpscale: value)),
  );

  void continueWithoutUpscale() => setSkipUpscale(true);

  // --- Run ----------------------------------------------------------------

  Future<void> forge() async {
    if (!state.canForge) return;
    await _run?.cancel();
    final request = ForgeRequest(
      text: state.input.text!,
      settings: state.settings,
      baseName: state.input.baseName,
      engine: state.engine,
      game: _game,
      sheetTexts: strings.sheetTexts,
    );
    // FT-097 : la phrase « N artworks changés » de Terminé.
    final changed = state.preview?.modifiedCount ?? 0;
    emit(
      state.copyWith(
        phase: ForgePhase.running,
        // FT-121 : l'export et l'avis d'import de l'Aperçu se referment.
        deckExport: null,
        importNotice: null,
        changedArtworks: changed,
        settingsOpen: false,
        preview: null,
        summary: null,
        outcome: null,
        failure: null,
        warnings: const ForgeWarnings(),
        run: const RunProgress(),
        steps: [
          for (final step in ForgeStep.values)
            StepProgress(step: step, status: StepStatus.todo),
        ],
      ),
    );
    _run = _pipeline.run(request).listen(_onEvent);
  }

  /// Le PDF est écrit : Terminé (FT-095, seule sortie).
  void _outputArrived(ForgeOutcome outcome) {
    _run = null;
    unawaited(_refreshCache());
    emit(
      state.copyWith(
        phase: ForgePhase.done,
        outcome: outcome,
        steps: _step(ForgeStep.pdf, StepStatus.done, detail: ''),
      ),
    );
  }

  // --- Sortie et impression (FT-012) ----------------------------------------

  void _setPrint(PrintSettings print) =>
      _setSettings(state.settings.copyWith(print: print));

  /// FT-076 : la sortie et les réglages d'impression changent le PDF, donc
  /// le conseil de remplissage d'un Aperçu ouvert.
  void _setSettings(ForgeSettings settings) {
    final p = state.preview;
    emit(
      state.copyWith(
        settings: settings,
        preview: p == null ? null : _withFill(p, settings),
      ),
    );
  }

  void setPaper(PaperSize paper) =>
      _setPrint(state.settings.print.copyWith(paper: paper));

  void setBleed(Bleed bleed) =>
      _setPrint(state.settings.print.copyWith(bleed: bleed));

  void setDuplex(Duplex duplex) =>
      _setPrint(state.settings.print.copyWith(duplex: duplex));

  void setCutMarks(CutMarks cutMarks) =>
      _setPrint(state.settings.print.copyWith(cutMarks: cutMarks));

  void setCutLayout(CutLayout cutLayout) =>
      _setPrint(state.settings.print.copyWith(cutLayout: cutLayout));

  void setCardMarks(CardMarks cardMarks) =>
      _setPrint(state.settings.print.copyWith(cardMarks: cardMarks));

  // --- Détail des traits aux cartes (FT-132, Q2) ----------------------------

  void setCardMarkPlacement(CardMarkPlacement placement) =>
      _setPrint(state.settings.print.copyWith(cardMarkPlacement: placement));

  /// Bornée à 1–6 mm et arrondie au pas de 0,5.
  void setCardMarkLength(double mm) =>
      _setPrint(state.settings.print.withCardMarkLength(mm));

  /// Bornée à 0,05–0,5 mm et arrondie au pas de 0,05.
  void setCardMarkWidth(double mm) =>
      _setPrint(state.settings.print.withCardMarkWidth(mm));

  void setCardMarkColor(CardMarkColor color) =>
      _setPrint(state.settings.print.copyWith(cardMarkColor: color));

  // --- Cartes à deux côtés (FT-132, Q3) --------------------------------------

  void setTwoSided(TwoSidedPrint value) =>
      _setPrint(state.settings.print.copyWith(twoSided: value));

  // --- Couleur d'impression (FT-060) ---------------------------------------

  void setColorPreset(ColorPreset preset) =>
      _setPrint(state.settings.print.withColorPreset(preset));

  void setCustomMidtones(int midtones) =>
      _setPrint(state.settings.print.withCustomColor(midtones: midtones));

  void setCustomVibrance(int vibrance) =>
      _setPrint(state.settings.print.withCustomColor(vibrance: vibrance));

  /// Carte d'exemple de l'onglet Rendu : les cinq premières entrées de la
  /// decklist sont résolues d'un coup, la première carte non extra avec une
  /// face avant est retenue. Une résolution par decklist.
  Future<void> loadRenderSample() async {
    final input = state.input;
    final text = input.text;
    if (text == null || text.trim().isEmpty) return;
    if (_sampleInput == input && state.renderSample is! RenderSampleFailed) {
      return;
    }
    final entries = _parser.parse(text).entries.take(5).toList();
    if (entries.isEmpty) return;
    _sampleInput = input;
    emit(state.copyWith(renderSample: const RenderSampleLoading()));
    RenderSampleState next;
    try {
      final result = await _cardResolver.resolve(entries);
      next = const RenderSampleFailed('aucune carte');
      for (final e in entries) {
        final card = result.resolved[e.key];
        if (card == null || card.kind.isExtra) continue;
        final front = card.faces
            .where((f) => f.side == FaceSide.front)
            .firstOrNull;
        if (front == null) continue;
        next = RenderSampleReady(
          RenderSample(
            key: card.key,
            name: card.name,
            code: [
              if (card.set case final set?) set.toUpperCase(),
              ?card.number,
            ].join(' '),
            front: front,
            thumbnailUrl: card.thumbnailUrl,
            illustration: card.illustration,
          ),
        );
        break;
      }
    } on SourceError catch (e) {
      next = RenderSampleFailed('$e');
    }
    if (isClosed || _sampleInput != input) return;
    emit(state.copyWith(renderSample: next));
  }

  /// Planche couleur (FT-060) : la carte d'exemple imprimée avec chaque
  /// correction, écrite dans le dossier de sortie puis ouverte — même geste
  /// que la planche de calibrage (FT-057).
  Future<void> buildColorSheet() async {
    if (state.colorSheet is ColorSheetRunning) return;
    emit(state.copyWith(colorSheet: const ColorSheetRunning()));
    final path = joinOutputPath(
      state.settings.outputDir,
      PrintPlanner.colorSheetFileName,
    );
    try {
      await loadRenderSample();
      final sample = switch (state.renderSample) {
        RenderSampleReady(:final sample) => sample,
        RenderSampleFailed(:final reason) => throw StateError(reason),
        _ => throw StateError('aucune decklist'),
      };
      final image = await _imageCache.fetch(
        _game.cacheKey(sample.key),
        sample.front,
      );
      final rows = [
        ColorSheetRow('Sans', imagePath: image.path),
        ...await _sheetUpscales(sample, image.path),
      ];
      if (isClosed) return;
      emit(state.copyWith(colorSheet: const ColorSheetRunning()));
      await _pdfWriter.write(
        pdfPath: path,
        plan: PrintPlanner(format: _game.format, texts: strings.sheetTexts)
            .colorSheetPlan(
              state.settings.print,
              rows: rows,
              title: sample.title,
              model: state.settings.model ?? '—',
            ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      emit(state.copyWith(colorSheet: ColorSheetFailed(_reason(e))));
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(colorSheet: ColorSheetReady(path)));
    final sharer = _sharer;
    if (sharer != null) {
      await sharer.shareFiles([path]);
    } else {
      await _fileRevealer.open(path);
    }
  }

  /// Lignes `×2` et `×4` de la planche (FT-061) : upscales de la carte
  /// d'exemple, repris du cache ou calculés, ou la raison de leur absence.
  /// FT-067 : sur A3 / Tabloid, une seule ligne, au facteur du réglage
  /// `Échelle` — la case choisie ressemble alors au tirage.
  Future<List<ColorSheetRow>> _sheetUpscales(
    RenderSample sample,
    String rawPath,
  ) async {
    final settings = state.settings;
    final scales = [
      for (final s
          in settings.print.paper.half != null
              ? [settings.scale]
              : const [Scale.x2, Scale.x4])
        (s, s.label),
    ];
    final engine = state.engine;
    final model = settings.model;
    final missing = settings.skipUpscale
        ? strings.sheetTexts.upscaleDisabled
        : engine is! EngineReady || model == null
        ? strings.sheetTexts.upscaleUnavailable
        : null;
    if (missing != null || engine is! EngineReady || model == null) {
      return [
        for (final (_, label) in scales) ColorSheetRow(label, missing: missing),
      ];
    }
    emit(
      state.copyWith(
        colorSheet: ColorSheetRunning(
          upscaling: true,
          scales: [for (final (_, label) in scales) label].join(', '),
        ),
      ),
    );
    return [
      for (final (scale, label) in scales)
        switch (await _sampleUpscaler.upscale(
          key: _game.cacheKey(sample.key),
          side: sample.front.side,
          rawPath: rawPath,
          engine: engine,
          model: model,
          scale: scale,
        )) {
          final path? => await _sheetBlend(sample, rawPath, path, label),
          null => ColorSheetRow(
            label,
            missing: strings.sheetTexts.upscaleFailed,
          ),
        },
    ];
  }

  /// FT-063 : sous 100 %, la ligne upscalée d'une carte au cadre reconnu
  /// mêle l'illustration d'origine, comme la forge ; sinon telle quelle, et
  /// en upscale complet si le mélange échoue.
  Future<ColorSheetRow> _sheetBlend(
    RenderSample sample,
    String rawPath,
    String upscaledPath,
    String label,
  ) async {
    final settings = state.settings;
    final percent = settings.illustrationUpscale;
    final blender = _illustrationBlender;
    final box = sample.illustration;
    final engine = state.engine;
    final model = settings.model;
    if (percent >= 100 ||
        blender == null ||
        box == null ||
        engine is! EngineReady ||
        model == null) {
      return ColorSheetRow(label, imagePath: upscaledPath);
    }
    final scale = Scale.values.firstWhere((s) => s.label == label);
    try {
      return ColorSheetRow(
        label,
        imagePath: await blender.blend(
          key: _game.cacheKey(sample.key),
          side: sample.front.side,
          rawPath: rawPath,
          upscaledPath: upscaledPath,
          box: box,
          percent: percent,
          engine: engine.version,
          model: model,
          scale: scale,
        ),
        illustration: percent,
      );
    } on Object {
      return ColorSheetRow(label, imagePath: upscaledPath);
    }
  }

  static String _reason(Object e) => switch (e) {
    StateError(:final message) => message,
    _ => '$e',
  };

  /// Vignettes de l'Aperçu en couleurs d'impression (FT-060) ; no-op hors
  /// `preview`.
  void togglePreviewPrintColors() {
    final preview = state.preview;
    if (preview == null) return;
    emit(
      state.copyWith(
        preview: preview.copyWith(printColors: !preview.printColors),
      ),
    );
  }

  Future<void> chooseBackImage() async {
    final path = await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    _setPrint(
      state.settings.print.copyWith(backImagePath: path, backPreset: null),
    );
  }

  /// Dos intégré (FT-030) : l'asset est copié sur disque, le pipeline lit ce
  /// chemin comme une image personnalisée.
  Future<void> chooseBackPreset(BackPreset preset) async {
    if (!preset.availableFor(_game.id)) return;
    final path = await _backImageStore.materialize(preset, game: _game.id);
    if (isClosed) return;
    _setPrint(
      state.settings.print.copyWith(backImagePath: path, backPreset: preset),
    );
  }

  void clearBackImage() => _setPrint(
    state.settings.print.copyWith(backImagePath: null, backPreset: null),
  );

  Future<void> openPdf() => openPdfAt(0);

  /// Ouvre le PDF de rang [index] (FT-054 : un run peut en écrire deux).
  Future<void> openPdfAt(int index) async {
    final pdfs = state.outcome?.pdfs ?? const [];
    if (index >= pdfs.length) return;
    final pdf = pdfs[index];
    if (pdf.pageCount == 0) return;
    await _fileRevealer.open(pdf.path);
  }

  // --- Partage (EN-001, mobile) ---------------------------------------------

  /// Partage les PDF produits — les deux ensemble quand le plan a été scindé
  /// (FT-054) ; rien sans PDF ni sans port (desktop).
  Future<void> sharePdf() async {
    final sharer = _sharer;
    final paths = [
      for (final pdf in state.outcome?.pdfs ?? const <PdfOutcome>[])
        if (pdf.pageCount > 0) pdf.path,
    ];
    if (sharer == null || paths.isEmpty) return;
    await sharer.shareFiles(paths);
  }

  /// FT-086 : remet chaque PDF qui a des pages au révélateur, dans l'ordre du
  /// résultat (recto-verso puis recto, FT-054) — sur le web, un
  /// téléchargement. Ne passe jamais par le partageur.
  Future<void> downloadPdfs() async {
    for (final pdf in state.outcome?.pdfs ?? const <PdfOutcome>[]) {
      if (pdf.pageCount > 0) await _fileRevealer.reveal(pdf.path);
    }
  }

  /// Partage la decklist courante — celle réécrite par les choix d'impression
  /// de l'Aperçu ; rien à vide ni sans port (desktop).
  Future<void> shareDecklist() async {
    final sharer = _sharer;
    final text = state.input.text;
    if (sharer == null || text == null || text.trim().isEmpty) return;
    await sharer.shareText(text);
  }

  Future<void> retry() => forge();

  Future<void> cancel() async {
    await _run?.cancel();
    _run = null;
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        summary: null,
        steps: const [],
        warnings: const ForgeWarnings(),
      ),
    );
  }

  void _onEvent(ForgeEvent event) {
    if (state.phase != ForgePhase.running) return;
    switch (event) {
      case ParseCompleted(
        :final lineCount,
        :final cardCount,
        :final unrecognized,
      ):
        emit(
          state.copyWith(
            summary: RunSummary(lineCount: lineCount, cardCount: cardCount),
            warnings: state.warnings.copyWith(unrecognized: unrecognized),
            steps: _step(
              ForgeStep.parse,
              StepStatus.done,
              detail: strings.parseDetail(lineCount, cardCount),
            ),
          ),
        );
      case ResolveProgress(
        :final uniqueCount,
        :final batchIndex,
        :final batchCount,
      ):
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.resolve,
              StepStatus.active,
              detail: strings.resolveDetail(
                uniqueCount,
                batchIndex,
                batchCount,
              ),
              fraction: batchIndex / batchCount,
            ),
            run: state.run.copyWith(fraction: batchIndex / batchCount),
          ),
        );
      case ResolveCompleted(:final notFound, :final found):
        emit(
          state.copyWith(
            warnings: state.warnings.copyWith(notFound: notFound),
            steps: _step(ForgeStep.resolve, StepStatus.done),
            run: state.run.copyWith(found: found, fraction: null),
          ),
        );
      case DownloadStarted(:final names):
        // FT-096 : la grille de l'écran En cours.
        emit(
          state.copyWith(
            run: state.run.copyWith(
              images: [for (final name in names) RunImage(name: name)],
              imageCount: names.length,
              done: 0,
              total: names.length,
              fraction: 0.0,
            ),
          ),
        );
      case DownloadProgress(
        :final done,
        :final total,
        :final cacheHits,
        :final path,
      ):
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.download,
              done >= total ? StepStatus.done : StepStatus.active,
              detail: strings.downloadDetail(done, total, cacheHits),
              fraction: total == 0 ? 1 : done / total,
            ),
            run: state.run.copyWith(
              images: [
                for (final (i, image) in state.run.images.indexed)
                  i == done - 1 ? image.copyWith(path: path) : image,
              ],
              done: done,
              total: total,
              fraction: total == 0 ? 1.0 : done / total,
              cacheHits: cacheHits,
              imageCount: total,
            ),
          ),
        );
      case UpscaleStarted(
        :final model,
        :final scale,
        :final reused,
        :final ready,
      ):
        _reused = reused;
        _etaStart = null;
        _etaBlend = false;
        final count = _imageTotal;
        emit(
          state.copyWith(
            steps: _step(
              ForgeStep.upscale,
              StepStatus.active,
              detail: upscaleDetail(model, scale),
            ),
            run: _ready(ready).copyWith(
              done: reused,
              total: count,
              fraction: count == 0 ? null : reused / count,
            ),
          ),
        );
      case UpscaleImagesReady(:final indexes):
        emit(state.copyWith(run: _ready(indexes)));
      case UpscaleProgress(:final done, :final total, :final fraction):
        // FT-096 : le compteur de l'écran En cours compte toutes les images,
        // cache compris ; sa barre avance aussi dans l'image en cours.
        final all = _reused + total;
        final finished = _reused + done;
        // FT-014 : compteur de la carte en cours, barre **par carte**.
        emit(
          state.copyWith(
            run: state.run.copyWith(
              done: finished,
              total: all,
              fraction: all == 0
                  ? 1.0
                  : ((finished + fraction) / all).clamp(0.0, 1.0),
            ),
            steps: _step(
              ForgeStep.upscale,
              StepStatus.active,
              detail: upscaleProgressDetail(
                state.settings.model ?? '',
                state.settings.scale,
                done,
                total,
              ),
              fraction: fraction,
              eta: _eta(
                blend: false,
                done: done,
                work: done + fraction,
                total: total,
              ),
            ),
          ),
        );
      case UpscaleCompleted():
        final count = _imageTotal;
        emit(
          state.copyWith(
            steps: _step(ForgeStep.upscale, StepStatus.done),
            run: _allReady().copyWith(done: count, total: count, fraction: 1.0),
          ),
        );
      case BlendProgress(:final done, :final total, :final percent):
        // FT-069 : l'étape 4 reprend pendant le mélange de l'illustration.
        final model = state.settings.model ?? '';
        final scale = state.settings.scale;
        emit(
          state.copyWith(
            run: state.run.copyWith(
              done: done,
              total: total,
              fraction: total == 0 ? 1.0 : done / total,
              blendPercent: percent,
            ),
            steps: done >= total
                ? _step(
                    ForgeStep.upscale,
                    StepStatus.done,
                    detail: strings.blendDetail(model, scale, percent),
                    fraction: 1,
                  )
                : _step(
                    ForgeStep.upscale,
                    StepStatus.active,
                    detail: strings.blendDetail(
                      model,
                      scale,
                      percent,
                      done: done,
                      total: total,
                    ),
                    fraction: total == 0 ? 1 : done / total,
                    eta: _eta(
                      blend: true,
                      done: done,
                      work: done.toDouble(),
                      total: total,
                    ),
                  ),
          ),
        );
      case UpscaleSkipped(:final reason):
        emit(
          state.copyWith(
            warnings: state.warnings.copyWith(upscaleSkipped: reason),
            steps: _step(ForgeStep.upscale, StepStatus.skipped, detail: ''),
            run: _allReady(),
          ),
        );
      case PdfStarted():
        emit(
          state.copyWith(
            steps: _step(ForgeStep.pdf, StepStatus.active, detail: ''),
            run: state.run.copyWith(fraction: null),
          ),
        );
      case PdfProgress(:final done, :final total):
        emit(
          state.copyWith(
            run: state.run.copyWith(
              done: done,
              total: total,
              fraction: total == 0 ? 1.0 : done / total,
            ),
            steps: _step(
              ForgeStep.pdf,
              StepStatus.active,
              detail: strings.pdfDetail(done, total),
              fraction: total == 0 ? 1 : done / total,
            ),
          ),
        );
      case PdfCompleted(:final documents, :final fill):
        if (fill != null && fill.free > 0) {
          emit(
            state.copyWith(warnings: state.warnings.copyWith(sheetFill: fill)),
          );
        }
        _outputArrived(
          ForgeOutcome(
            // FT-054 : un fichier, ou le recto-verso puis le recto.
            pdfs: [
              for (final pdf in documents)
                PdfOutcome(
                  path: pdf.path,
                  pageCount: pdf.pageCount,
                  bytes: pdf.bytes,
                  paper: state.settings.print.paper.label,
                  duplexPages: pdf.duplexPages,
                  kind: pdf.kind,
                  // FT-046 : les vignettes mobiles se rendent depuis le plan.
                  plan: pdf.plan,
                ),
            ],
          ),
        );
      case Failed(:final failure):
        _run = null;
        unawaited(_refreshCache());
        emit(
          state.copyWith(
            phase: ForgePhase.failed,
            failure: failure,
            steps: const [],
            summary: null,
          ),
        );
    }
  }

  /// FT-096 : images reprises du cache d'upscale, comptées avec celles du
  /// moteur dans le compteur de l'écran En cours.
  int _reused = 0;

  /// Images du run : la grille si elle est connue, sinon le total du
  /// téléchargement.
  int get _imageTotal => state.run.images.isNotEmpty
      ? state.run.images.length
      : state.run.imageCount;

  RunProgress _ready(Set<int> indexes) => state.run.copyWith(
    images: [
      for (final (i, image) in state.run.images.indexed)
        indexes.contains(i) ? image.copyWith(ready: true) : image,
    ],
  );

  RunProgress _allReady() => state.run.copyWith(
    images: [for (final image in state.run.images) image.copyWith(ready: true)],
  );

  /// Copie des étapes avec une étape mise à jour. `detail` absent = conservé,
  /// `fraction` absent = effacé (une étape terminée n'a plus de barre).
  List<StepProgress> _step(
    ForgeStep step,
    StepStatus status, {
    String? detail,
    double? fraction,
    StepEta? eta,
  }) {
    return [
      for (final s in state.steps)
        if (s.step == step)
          StepProgress(
            step: step,
            status: status,
            detail: detail ?? s.detail,
            fraction: fraction,
            eta: eta,
          )
        else
          s,
    ];
  }

  /// Le panneau Réglages affiche l'état du cache : on le relit après chaque
  /// run, qui a pu y ajouter des images.
  Future<void> _refreshCache() async {
    final stats = await _cacheInspector.stats();
    if (isClosed) return;
    emit(state.copyWith(cache: stats));
  }

  // --- Terminé ------------------------------------------------------------

  Future<void> reveal() async {
    final path = state.outcome?.revealPath;
    if (path == null) return;
    await _fileRevealer.reveal(path);
  }

  void newDecklist() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        input: const NoDecklist(),
        summary: null,
        steps: const [],
        outcome: null,
        warnings: const ForgeWarnings(),
        failure: null,
        changedArtworks: 0,
        run: const RunProgress(),
        deckExport: null,
        importNotice: null,
      ),
    );
  }

  /// FT-097 : « Modifier la decklist » à Terminé, retour au Repos avec la
  /// decklist.
  void editDecklist() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        summary: null,
        steps: const [],
        outcome: null,
        warnings: const ForgeWarnings(),
        failure: null,
        changedArtworks: 0,
        run: const RunProgress(),
      ),
    );
  }

  /// FT-129 : le logo de la barre — Réglages fermés, puis le geste de
  /// l'écran : « Retour » en Aperçu, « Modifier la decklist » à Terminé.
  /// Sans effet hors de [ForgeState.canGoHome].
  void goHome() {
    if (!state.canGoHome) return;
    if (state.settingsOpen) emit(state.copyWith(settingsOpen: false));
    if (state.phase == ForgePhase.preview) {
      closePreview();
    } else {
      editDecklist();
    }
  }

  // --- Aperçu (FT-009) ----------------------------------------------------

  /// Parse et résout la decklist, puis affiche la grille. Le pipeline n'est
  /// pas lancé : l'Aperçu est une étape de revue, avant « Forger ».
  /// [tokens] (FT-048, mobile) : ouvre directement le sous-écran Jetons.
  Future<void> openPreview({bool tokens = false}) async {
    if (!state.canForge) return;
    final text = state.input.text!;
    final parsed = _parser.parse(text);
    if (parsed.entries.isEmpty) {
      emit(
        state.copyWith(
          phase: ForgePhase.failed,
          failure: NoCardRecognized(
            lineCount: parsed.entries.length + parsed.unrecognized.length,
          ),
          preview: null,
        ),
      );
      return;
    }
    final summary = RunSummary(
      lineCount: parsed.entries.length,
      cardCount: parsed.entries.fold(0, (sum, e) => sum + e.qty),
    );
    final uniqueKeys = parsed.entries.map((e) => e.key).toSet();
    emit(
      state.copyWith(
        phase: ForgePhase.preview,
        settingsOpen: false,
        failure: null,
        preview: PreviewState(
          summary: summary,
          loading: true,
          skeletonCount: uniqueKeys.length,
          tokensOpen: tokens,
          warnings: ForgeWarnings(unrecognized: parsed.unrecognized),
        ),
      ),
    );

    final ResolveResult result;
    try {
      result = await _cardResolver.resolve(parsed.entries);
    } on SourceError catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          phase: ForgePhase.failed,
          failure: _mapSourceError(e),
          preview: null,
        ),
      );
      return;
    }
    if (isClosed || state.phase != ForgePhase.preview) return;

    // Cartes d'abord ; les extras écrits dans la decklist (section
    // `// Jetons`, FT-021) sont des jetons cochés avec leur quantité, les
    // lignes paires (FT-023) fixent des dos et le mode recto-verso.
    final creators =
        _game.tokens?.detector.creators(result.resolved.values) ?? const {};
    // FT-077 : Mes designs, puis les lignes `[perso: <nom>]` liées ;
    // FT-113 : les jetons aussi.
    final library = DesignLibrary(await _loadDesigns());
    if (isClosed || state.phase != ForgePhase.preview) return;
    final section = _sectionTokens(
      parsed.entries,
      result,
      creators,
      library: library,
    );
    _lastResolve = result;
    final preferred = state.settings.preferredLanguage;
    final ({List<PreviewCard> cards, List<LanguageFallback> fallbacks})? built;
    try {
      built = await _buildCards(
        parsed.entries,
        result,
        library: library,
        preferred: preferred,
      );
    } on SourceError catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          phase: ForgePhase.failed,
          failure: _mapSourceError(e),
          preview: null,
        ),
      );
      return;
    }
    if (built == null || isClosed || state.phase != ForgePhase.preview) {
      return;
    }
    final cards = built.cards;
    final preview = state.preview!.copyWith(
      preferredLanguage: preferred,
      languageFallbacks: built.fallbacks,
      fallbacksOpen: false,
      loading: false,
      cards: cards,
      originals: {
        for (final id in {for (final c in cards) c.groupId})
          id: _composition(cards, id),
      },
      undo: null,
      tokens: section.tokens,
      tokenPins: section.pins,
      tokenDuplex: parsed.hasTokenSection ? section.anyPair : true,
      // FT-114 AC-8 : un jeu sans jetons (Pokémon) n'en charge pas.
      tokensLoading: _game.hasTokens,
      warnings: state.preview!.warnings.copyWith(notFound: result.notFound),
      designs: library,
      crop: null,
      notice: null,
    );
    emit(state.copyWith(preview: _withFill(preview)));
    // FT-082 : « basse déf. » retiré au fil des réponses de Gatherer.
    unawaited(_checkCardScans());

    await _loadTokens(
      result,
      hasSection: parsed.hasTokenSection,
      creators: creators,
    );
  }

  /// Construction des cartes en cours : une plus récente rend les
  /// précédentes caduques (leur résultat et leur avancement sont ignorés).
  int _cardsBuild = 0;

  /// Cartes de l'Aperçu (hors jetons) : langue de chaque ligne (FT-079),
  /// puis designs liés (FT-077), puis groupes (FT-065). `null` : dépassée
  /// par une construction plus récente.
  Future<({List<PreviewCard> cards, List<LanguageFallback> fallbacks})?>
  _buildCards(
    List<DeckEntry> entries,
    ResolveResult result, {
    required DesignLibrary library,
    required CardLanguage preferred,
  }) async {
    final build = ++_cardsBuild;
    bool current() => build == _cardsBuild && !isClosed;
    // L'avancement affiché est celui de la construction la plus récente.
    final shown = state.preview;
    if (shown != null && shown.languageProgress != null) {
      emit(state.copyWith(preview: shown.copyWith(languageProgress: null)));
    }
    var bound = entries;
    var resolved = result.resolved;
    var fallbacks = const <LanguageFallback>[];
    final localizer = _languageLocalizer;
    final wanted = wantedLocalizations(entries, resolved, preferred: preferred);
    if (localizer != null && wanted.isNotEmpty) {
      // Une requête par impression × langue encore inconnue : l'avancement
      // s'affiche (« Français 34 / 83 ») ; la langue des lignes suffixées à
      // défaut.
      final language = preferred != CardLanguage.en
          ? preferred
          : wanted.first.$2;
      void progress(int done, int total) {
        final p = state.preview;
        if (!current() || p == null) return;
        emit(
          state.copyWith(
            preview: p.copyWith(
              languageProgress: LanguageProgress(
                language: language,
                done: done,
                total: total,
              ),
            ),
          ),
        );
      }

      try {
        final languages = await localizer.localize(
          entries,
          resolved,
          preferred: preferred,
          onProgress: progress,
          // FT-082 : Gatherer n'est demandé qu'en arrière-plan, une fois
          // l'Aperçu affiché (_checkCardScans) ; les vignettes restent Scryfall.
          withScans: false,
        );
        bound = languages.entries;
        resolved = languages.resolved;
        fallbacks = languages.fallbacks;
      } finally {
        final p = state.preview;
        if (current() && p != null && p.languageProgress != null) {
          emit(state.copyWith(preview: p.copyWith(languageProgress: null)));
        }
      }
      if (!current()) return null;
    }
    final designs = bindDesigns(bound, resolved, library);
    final fallen = {for (final f in fallbacks) f.printKey};
    final cards = _groupCards(
      _previewCards(
        designs.entries,
        ResolveResult(resolved: designs.resolved, notFound: result.notFound),
        extras: false,
        library: library,
        fallen: fallen,
        preferred: preferred,
      ),
    );
    return (cards: _sharpCards(cards), fallbacks: fallbacks);
  }

  /// Reconstruit les cartes depuis la decklist courante (FT-079) : langue
  /// préférée changée, ou impression choisie pour un groupe non anglais. La
  /// carte ouverte reste ouverte (même carte, même impression si possible).
  Future<bool> _rebuildCards({
    required CardLanguage preferred,
    bool reresolve = false,
  }) async {
    final p = state.preview;
    final text = state.input.text;
    if (p == null || text == null || state.phase != ForgePhase.preview) {
      return false;
    }
    final parsed = _parser.parse(text);
    var result = _lastResolve;
    final before = _cardsBuild;
    try {
      if (reresolve || result == null) {
        result = await _cardResolver.resolve(parsed.entries);
        // Une construction partie pendant la résolution prime.
        if (before != _cardsBuild) return false;
        _lastResolve = result;
      }
      final built = await _buildCards(
        parsed.entries,
        result,
        library: state.preview?.designs ?? p.designs,
        preferred: preferred,
      );
      if (built == null || isClosed || state.preview == null) return false;
      final q = state.preview!;
      final was = q.openCard;
      CardKey? open;
      if (was != null) {
        final group = [
          for (final c in built.cards)
            if (c.groupId == was.groupId) c,
        ];
        open =
            (group.where((c) => c.printKey == was.printKey).firstOrNull ??
                    group.firstOrNull)
                ?.key;
      }
      emit(
        state.copyWith(
          preview: q.copyWith(
            cards: built.cards,
            languageFallbacks: built.fallbacks,
            preferredLanguage: preferred,
            open: open ?? (was == null ? null : q.open),
          ),
        ),
      );
      unawaited(_checkCardScans());
      return true;
    } on SourceError {
      return false;
    }
  }

  /// « Langue préférée » (FT-079) : enregistrée (EN-004) ; Aperçu ouvert,
  /// les lignes sans suffixe passent dans cette langue, **sans réécrire la
  /// decklist**, avec un résumé annulable.
  Future<void> setPreferredLanguage(CardLanguage language) async {
    final before = state.settings.preferredLanguage;
    if (language == before) return;
    _setSettings(state.settings.copyWith(preferredLanguage: language));
    final p = state.preview;
    if (p == null || p.loading || state.phase != ForgePhase.preview) return;
    final ok = await _rebuildCards(preferred: language);
    if (!ok || isClosed || state.preview == null) return;
    unawaited(_loadOpenLanguages());
    final q = state.preview!;
    if (language == CardLanguage.en) return;
    emit(
      state.copyWith(
        preview: q.copyWith(
          undo: PreviewUndo(
            kind: PreviewUndoKind.languageApplied,
            name: strings.cardLanguageLabel(language),
            qty: q.cards.where((c) => c.lang == language).length,
            code: '',
            fallbacks: q.fallbackCount,
            language: language,
            previousLanguage: before,
            previousText: state.input.text ?? '',
            previous: p.copyWith(undo: null),
          ),
        ),
      ),
    );
  }

  /// « Voir » : la liste des cartes restées en anglais.
  void showFallbacks() {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(fallbacksOpen: !p.fallbacksOpen)));
    if (p.fallbacksOpen) return;
    // FT-080 : « · MID 122 existe en français. » pour chaque carte.
    for (final c in p.cards) {
      final oracle = c.identity;
      if (!c.fallback || oracle == null) continue;
      unawaited(
        _loadLanguagePrintings(oracle, c.explicitLang ?? p.preferredLanguage),
      );
    }
  }

  /// Jetons écrits dans la decklist : quantités cumulées par impression (le
  /// dos d'une paire compte aussi), un pin `recto → dos` par ligne paire.
  static ({
    List<PreviewToken> tokens,
    Map<CardKey, CardKey?> pins,
    bool anyPair,
  })
  _sectionTokens(
    List<DeckEntry> entries,
    ResolveResult result,
    Map<String, Set<CardKey>> creators, {
    DesignLibrary library = const DesignLibrary([]),
  }) {
    final tokens = <CardKey, PreviewToken>{};
    final pins = <CardKey, CardKey?>{};
    var anyPair = false;
    CardKey add(DeckEntry entry, ResolvedCard card) {
      // FT-113 : un jeton `[perso: <nom>]` connu est habillé de son design.
      final design = switch (entry.design) {
        final name? => library.byName(name),
        null => null,
      };
      final bound = design != null && design.identity == card.identity;
      final c = bound
          ? _previewCard(
              entry.withDesignId(design.id),
              designCard(card, design),
              entry.qty,
              print: card,
              library: library,
            )
          : _previewCard(entry, card, entry.qty);
      final existing = tokens[c.key];
      tokens[c.key] = existing == null
          ? PreviewToken(
              card: c,
              kind: card.kind,
              enabled: true,
              creators: creators[card.name] ?? const {},
            )
          : existing.copyWith(
              card: existing.card.withQty(existing.card.qty + entry.qty),
            );
      return c.key;
    }

    for (final e in entries) {
      final front = result.resolved[e.key];
      if (front == null || !front.kind.isExtra) continue;
      final frontKey = add(e, front);
      final backEntry = e.backAsEntry;
      if (backEntry == null) continue;
      final back = result.resolved[backEntry.key];
      if (back == null) continue;
      final backKey = add(backEntry, back);
      anyPair = true;
      pins.putIfAbsent(frontKey, () => backKey);
    }
    return (tokens: tokens.values.toList(), pins: pins, anyPair: anyPair);
  }

  /// Détecte et résout les jetons créés par les cartes (FT-020) et les
  /// propose : cochés si la decklist n'a pas de section (c'est ce que Forger
  /// ferait), décochés sinon. Une erreur Scryfall ne casse pas l'Aperçu :
  /// pas de proposition.
  Future<void> _loadTokens(
    ResolveResult result, {
    required bool hasSection,
    required Map<String, Set<CardKey>> creators,
  }) async {
    // EN-006 : un jeu sans jetons ne propose rien.
    final support = _game.tokens;
    final parts = support == null
        ? const <RelatedPart>[]
        : support.detector.detect(result.resolved.values);
    var found = const <ResolvedCard>[];
    if (support != null && parts.isNotEmpty) {
      try {
        found = await support.resolver.resolve(
          parts,
          excludeIdentities: {
            for (final c in result.resolved.values) ?c.identity,
          },
        );
      } on SourceError {
        found = const [];
      }
    }
    if (isClosed || state.phase != ForgePhase.preview) return;
    final p = state.preview;
    if (p == null) return;
    final proposals = [
      for (final t in found)
        if (_tokenCard(t) case final card?)
          PreviewToken(
            card: card,
            kind: t.kind,
            enabled: !hasSection,
            creators: creators[t.name] ?? const {},
          ),
    ];
    emit(
      state.copyWith(
        preview: _withFill(
          p.copyWith(tokens: [...p.tokens, ...proposals], tokensLoading: false),
        ),
      ),
    );
  }

  static PreviewCard? _tokenCard(ResolvedCard t) {
    final set = t.set;
    final number = t.number;
    if (set == null || number == null) return null;
    final key = CardKey('${set.toLowerCase()}-$number');
    return PreviewCard(
      key: key,
      decklistKey: key,
      originalKey: key,
      name: t.name,
      set: set,
      number: number,
      qty: 1,
      dfc: t.faces.length > 1,
      thumbnailUrl: t.thumbnailUrl,
      backThumbnailUrl: t.backThumbnailUrl,
      identity: t.identity,
      unknownFrame: t.illustration == null,
      large: t.faces,
      details: t.details,
    );
  }

  // --- Jetons (FT-022) ----------------------------------------------------

  void toggleToken(CardKey key) => _updateTokens(
    (ts) => [
      for (final t in ts) t.key == key ? t.copyWith(enabled: !t.enabled) : t,
    ],
  );

  void setTokenQty(CardKey key, int qty) {
    if (qty < 1) return;
    _updateTokens(
      (ts) => [
        for (final t in ts)
          t.key == key ? t.copyWith(card: t.card.withQty(qty)) : t,
      ],
    );
  }

  void setAllTokens(bool enabled) =>
      _updateTokens((ts) => [for (final t in ts) t.copyWith(enabled: enabled)]);

  /// Recto-verso (un jeton par face) ou simple face (FT-024).
  void setTokenDuplex(bool duplex) {
    final p = state.preview;
    if (p == null) return;
    _emitTokens(p.copyWith(tokenDuplex: duplex));
  }

  /// Impose le dos de [front] (`null` : simple face). Ignoré si le recto
  /// n'est pas un jeton, si le dos est le recto lui-même, inconnu, ou déjà
  /// double face.
  void setTokenBack(CardKey front, CardKey? back) {
    final p = state.preview;
    if (p == null || p.tokens.every((t) => t.key != front)) return;
    if (back != null) {
      if (back == front) return;
      final target = p.tokens.where((t) => t.key == back).firstOrNull;
      if (target == null || target.card.dfc) return;
    }
    _emitTokens(p.copyWith(tokenPins: {...p.tokenPins, front: back}));
  }

  /// Panneau « Choisir le dos » de [front] ; ferme celui des impressions.
  void openBackPicker(CardKey front) {
    final p = state.preview;
    if (p == null || p.tokenFor(front) == null) return;
    emit(
      state.copyWith(
        preview: p.copyWith(
          backPicker: front,
          open: null,
          printings: PrintingsLoad.idle,
        ),
      ),
    );
  }

  void closeBackPicker() {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(backPicker: null)));
  }

  /// Quantité d'une tuile : les deux jetons d'une paire bougent ensemble
  /// (la tuile compte des cartes).
  void setPairQty(TokenPairing pairing, int qty) {
    if (qty < 1) return;
    final delta = qty - pairing.qty;
    if (delta == 0) return;
    final keys = {pairing.front, ?pairing.back};
    _updateTokens(
      (ts) => [
        for (final t in ts)
          keys.contains(t.key)
              ? t.copyWith(card: t.card.withQty(t.card.qty + delta))
              : t,
      ],
    );
  }

  /// FT-125 : case d'un éventail de jetons — coche ou décoche tous les
  /// exemplaires du jeton [groupId].
  void setTokenGroupEnabled(String groupId, bool enabled) => _updateTokens(
    (ts) => [
      for (final t in ts)
        t.card.groupId == groupId ? t.copyWith(enabled: enabled) : t,
    ],
  );

  /// FT-125 : compteur d'un éventail de jetons — « + » ajoute un exemplaire
  /// avec l'art du dernier, « − » retire le dernier (jamais sous 1).
  void stepTokenGroup(String groupId, int delta) {
    final p = state.preview;
    if (p == null || delta == 0) return;
    final groups = p.groupOf(groupId);
    if (groups.isEmpty || groups.any((g) => !_isToken(p, g.key))) return;
    final total = p.copyTotal(groupId);
    final next = total + delta.sign;
    if (next < 1) return;
    final slots = total >= 2
        ? p.slotsOf(groupId)
        : List.filled(total, CopyArt.of(groups.single));
    final last = slots.last;
    final owner = groups.firstWhere((g) => CopyArt.of(g) == last);
    final updated = [
      for (final g in groups)
        if (g.key != owner.key)
          g
        else if (g.qty + delta.sign > 0)
          g.withQty(g.qty + delta.sign),
    ];
    final nextSlots = delta > 0
        ? [...slots, last]
        : slots.sublist(0, slots.length - 1);
    // L'exemplaire ouvert retiré : le panneau passe au nouveau dernier.
    final ref = p.openCopyRef;
    CopyRef? copy = p.openCopy;
    var open = p.open;
    if (ref != null && ref.groupId == groupId) {
      final index = ref.index.clamp(0, next - 1);
      final art = nextSlots[index];
      open = updated.firstWhere((g) => CopyArt.of(g) == art).key;
      copy = next >= 2 ? CopyRef(groupId, index) : null;
    }
    _writeTokenGroups(
      p.copyWith(openCopy: copy),
      groups.first,
      updated,
      open: open,
      slots: nextSlots,
    );
  }

  /// FT-134 : compteur « Exemplaires » du panneau d'une carte. « + » ajoute
  /// un exemplaire avec l'art du dernier, à sa suite, et l'ouvre (QB3) ;
  /// « − » retire le dernier (Q2), jamais sous 1 (Q3). Seule la quantité de
  /// la ligne de cet art change dans la decklist (Q4). Sans effet sur un
  /// jeton (FT-125 a son compteur).
  void stepCardCopies(String groupId, int delta) {
    final p = state.preview;
    if (p == null || delta == 0) return;
    final groups = p.groupOf(groupId);
    if (groups.isEmpty || groups.any((g) => _isToken(p, g.key))) return;
    final step = delta.sign;
    final total = p.copyTotal(groupId);
    final next = total + step;
    if (next < 1) return;
    final slots = total >= 2
        ? p.slotsOf(groupId)
        : List.filled(total, CopyArt.of(groups.first));
    final last = slots.last;
    final owner = groups.firstWhere((g) => CopyArt.of(g) == last);
    final updated = [
      for (final g in groups)
        if (g.key != owner.key)
          g
        else if (g.qty + step > 0)
          g.withQty(g.qty + step),
    ];
    final nextSlots = step > 0
        ? [...slots, last]
        : slots.sublist(0, slots.length - 1);
    var open = p.open;
    var copy = p.openCopy;
    if (open != null && groups.any((g) => g.key == open)) {
      // L'exemplaire ajouté s'ouvre ; un exemplaire ouvert retiré laisse
      // la place au nouveau dernier.
      final index = step > 0
          ? next - 1
          : (p.openCopyRef?.index ?? 0).clamp(0, next - 1);
      open = updated.firstWhere((g) => CopyArt.of(g) == nextSlots[index]).key;
      copy = next >= 2 ? CopyRef(groupId, index) : null;
    }
    final text = stepCardLine(
      state.input.text ?? '',
      parser: _parser,
      lineKeys: owner.lineKeys,
      delta: step,
    );
    final placed = _placeCopies(
      p,
      groups.first,
      updated,
      open: open,
      slots: nextSlots,
    );
    final first = p.cards.indexWhere((c) => c.groupId == groupId);
    final rest = [
      for (final c in p.cards)
        if (c.groupId != groupId) c,
    ];
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: _withFill(
          p.copyWith(
            cards: [
              ...rest.sublist(0, first),
              ...placed.$1,
              ...rest.sublist(first),
            ],
            open: open,
            openCopy: copy,
            copySlots: placed.$2,
            summary: _summaryOf(text),
            undo: null,
          ),
        ),
      ),
    );
  }

  /// FT-134 : « Retirer du deck ». La carte quitte la grille et toutes ses
  /// lignes la decklist ; le panneau se ferme ; « … retirée du deck ·
  /// Annuler » rétablit le texte et l'Aperçu d'avant (Q5). Pas pour la
  /// seule carte du deck (Q3). Les jetons ne changent pas (Q8) : pour que
  /// Forger imprime ce qui est à l'écran, la section `// Jetons` s'écrit
  /// comme après toute action sur eux (FT-021).
  void removeCard(String groupId) {
    final p = state.preview;
    if (p == null || !p.canRemoveCard(groupId)) return;
    final groups = p.groupOf(groupId);
    final before = state.input.text ?? '';
    var text = removeCardLines(
      before,
      parser: _parser,
      lineKeys: {for (final g in groups) ...g.lineKeys},
    );
    if (p.tokens.isNotEmpty && !_parser.parse(text).hasTokenSection) {
      text = writeTokenSection(text, [
        for (final pairing in p.tokenPairings) _pairingLine(p, pairing),
      ]);
    }
    final openHere = p.open != null && groups.any((g) => g.key == p.open);
    final shown = groups.first;
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: _withFill(
          p.copyWith(
            cards: [
              for (final c in p.cards)
                if (c.groupId != groupId) c,
            ],
            copySlots: {...p.copySlots}..remove(groupId),
            flippedCopies: {
              for (final r in p.flippedCopies)
                if (r.groupId != groupId) r,
            },
            open: openHere ? null : p.open,
            openCopy: openHere ? null : p.openCopy,
            summary: _summaryOf(text),
            undo: PreviewUndo(
              kind: PreviewUndoKind.removed,
              name: shown.name,
              qty: p.copyTotal(groupId),
              code: shown.code,
              previousText: before,
              previous: p.copyWith(undo: null),
            ),
          ),
        ),
      ),
    );
  }

  /// FT-134 : le résumé du haut (« 20 lignes, 22 cartes ») recalculé sur la
  /// decklist réécrite, comme à l'ouverture de l'Aperçu.
  RunSummary _summaryOf(String text) {
    final parsed = _parser.parse(text);
    return RunSummary(
      lineCount: parsed.entries.length,
      cardCount: parsed.entries.fold(0, (sum, e) => sum + e.qty),
    );
  }

  /// Case d'une tuile : coche ou décoche tous ses jetons.
  void toggleTile(TokenPairing pairing) {
    final p = state.preview;
    if (p == null) return;
    final keys = {pairing.front, ?pairing.back};
    final allOn = p.tokens
        .where((t) => keys.contains(t.key))
        .every((t) => t.enabled);
    _updateTokens(
      (ts) => [
        for (final t in ts)
          keys.contains(t.key) ? t.copyWith(enabled: !allOn) : t,
      ],
    );
  }

  void _updateTokens(
    List<PreviewToken> Function(List<PreviewToken> tokens) update,
  ) {
    final p = state.preview;
    if (p == null) return;
    _emitTokens(p.copyWith(tokens: update(p.tokens)));
  }

  /// Toute action sur les jetons écrit la section `// Jetons` dans la
  /// decklist (section autoritaire, FT-021) : Forger imprime ce qui est à
  /// l'écran, que l'utilisateur passe ou non par « Retour ».
  void _emitTokens(PreviewState p) {
    final text = writeTokenSection(state.input.text ?? '', [
      for (final pairing in p.tokenPairings) _pairingLine(p, pairing),
    ]);
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: _withFill(p),
      ),
    );
  }

  /// `2 Treasure (TAFR) 15 // Soldier (TMKC) 3` ou `1 Treasure (TAFR) 15` ;
  /// FT-113 : `[perso: <nom>]` après le jeton qui porte un design (ou dont
  /// l'image manque).
  static String _pairingLine(PreviewState p, TokenPairing pairing) {
    String suffix(PreviewCard c) => switch (c.design?.name ?? c.missingDesign) {
      final name? => ' [perso: $name]',
      null => '',
    };
    final front = p.cardFor(pairing.front)!;
    final line =
        tokenLine(pairing.qty, front.name, front.set, front.number) +
        suffix(front);
    final backKey = pairing.back;
    if (backKey == null) return line;
    final back = p.cardFor(backKey)!;
    return '$line // ${back.name} (${back.set.toUpperCase()}) ${back.number}'
        '${suffix(back)}';
  }

  /// Les pins de jetons avec [from] renommé en [to] (FT-113).
  static Map<CardKey, CardKey?> _remapPins(
    Map<CardKey, CardKey?> pins,
    CardKey from,
    CardKey to,
  ) {
    CardKey? remap(CardKey? k) => k == from ? to : k;
    return {
      for (final MapEntry(key: k, value: v) in pins.entries)
        if (remap(k) != remap(v)) remap(k)!: remap(v),
    };
  }

  /// Conseil de remplissage (FT-017, seulement s'il reste des places) et
  /// remplissage du pied (FT-134, 0 compris).
  PreviewState _withFill(PreviewState p, [ForgeSettings? settings]) {
    final fill = _fillFromPreview(p, settings ?? state.settings);
    return p.copyWith(
      fill: fill,
      warnings: p.warnings.copyWith(
        sheetFill: fill != null && fill.free > 0 ? fill : null,
      ),
    );
  }

  /// Remplissage (FT-017) : le plan d'impression des cartes et des jetons
  /// cochés, avec des chemins d'image factices (seule la présence des faces
  /// compte). FT-134 : rendu même quand la dernière feuille est pleine.
  SheetFill? _fillFromPreview(PreviewState p, ForgeSettings settings) {
    final entries = <DeckEntry>[];
    final resolved = <CardKey, ResolvedCard>{};
    final images = <(CardKey, FaceSide), String>{};
    DeckEntry entryOf(PreviewCard c, int qty, {CardRef? back}) => DeckEntry(
      qty: qty,
      name: c.name,
      setCode: c.set.isEmpty ? null : c.set,
      number: c.number.isEmpty ? null : c.number,
      back: back,
    );
    void register(PreviewCard c) {
      final key = entryOf(c, 1).key;
      final sides = [FaceSide.front, if (c.dfc) FaceSide.back];
      resolved[key] = ResolvedCard(
        key: key,
        name: c.name,
        faces: [
          for (final side in sides)
            CardFace(side: side, imageUrl: Uri.parse('preview:${side.name}')),
        ],
      );
      for (final side in sides) {
        images[(key, side)] = 'preview';
      }
    }

    void add(PreviewCard c, int qty, {PreviewCard? back}) {
      final ref = back == null
          ? null
          : CardRef(
              name: back.name,
              setCode: back.set.isEmpty ? null : back.set,
              number: back.number.isEmpty ? null : back.number,
            );
      entries.add(entryOf(c, qty, back: ref));
      register(c);
      if (back != null) register(back);
    }

    for (final c in p.cards) {
      add(c, c.qty);
    }
    // FT-024 : une paire de jetons est une carte à deux faces.
    for (final pairing in p.tokenPairings) {
      add(
        p.cardFor(pairing.front)!,
        pairing.qty,
        back: pairing.back == null ? null : p.cardFor(pairing.back!),
      );
    }
    final fill = PrintPlanner(format: _game.format)
        .plan(
          entries: entries,
          resolved: resolved,
          images: images,
          settings: settings.print,
        )
        .fill;
    return fill;
  }

  /// Une tuile par carte unique résolue, dans l'ordre de première apparition,
  /// quantités fusionnées ; [extras] choisit les jetons / emblèmes / donjons
  /// (FT-022) ou les cartes.
  static List<PreviewCard> _previewCards(
    List<DeckEntry> entries,
    ResolveResult result, {
    required bool extras,
    DesignLibrary library = const DesignLibrary([]),
    Set<CardKey> fallen = const {},
    CardLanguage preferred = CardLanguage.en,
  }) {
    final quantities = <CardKey, int>{};
    final firstEntry = <CardKey, DeckEntry>{};
    for (final e in entries) {
      quantities.update(e.key, (q) => q + e.qty, ifAbsent: () => e.qty);
      firstEntry.putIfAbsent(e.key, () => e);
    }
    return [
      for (final MapEntry(key: decklistKey, value: qty) in quantities.entries)
        if (result.resolved[decklistKey] case final card?)
          if (card.kind.isExtra == extras)
            _previewCard(
              firstEntry[decklistKey]!,
              card,
              qty,
              print: result.resolved[firstEntry[decklistKey]!.printKey],
              library: library,
              fallen: fallen,
              preferred: preferred,
            ),
    ];
  }

  /// FT-065 : les lignes d'une même carte (même `oracle_id`) deviennent ses
  /// groupes, côte à côte à la place de la première ; deux lignes de la même
  /// impression, un seul groupe.
  static List<PreviewCard> _groupCards(List<PreviewCard> cards) {
    final byId = <String, List<PreviewCard>>{};
    for (final c in cards) {
      final groups = byId.putIfAbsent(c.groupId, () => []);
      final i = groups.indexWhere((g) => g.key == c.key);
      if (i < 0) {
        groups.add(c);
      } else {
        groups[i] = groups[i].mergedWith(c);
      }
    }
    return [for (final groups in byId.values) ...groups];
  }

  static Map<CardKey, int> _composition(List<PreviewCard> cards, String id) => {
    for (final c in cards)
      if (c.groupId == id) c.key: c.qty,
  };

  static PreviewCard _previewCard(
    DeckEntry entry,
    ResolvedCard card,
    int qty, {
    ResolvedCard? print,
    DesignLibrary library = const DesignLibrary([]),
    Set<CardKey> fallen = const {},
    CardLanguage preferred = CardLanguage.en,
  }) {
    // FT-079 : langue imprimée, choisie, ou repli anglais.
    final lang = CardLanguage.fromCode(card.lang) ?? CardLanguage.en;
    final wanted = effectiveLanguage(entry, preferred);
    final fallback =
        entry.resolvedLang == null &&
        wanted != CardLanguage.en &&
        fallen.contains(entry.printKey);
    final set = card.set ?? entry.setCode ?? '';
    final number = card.number ?? entry.number ?? '';
    final printingKey = set.isNotEmpty && number.isNotEmpty
        ? (lang == CardLanguage.en
              ? CardKey('${set.toLowerCase()}-$number')
              : CardKey('${set.toLowerCase()}-$number~${lang.code}'))
        : entry.key;
    // FT-077 : une ligne liée à un design est son propre groupe `perso-<id>`.
    if (entry.designId case final id?) {
      final design = library.byId(id)!;
      return PreviewCard(
        key: entry.key,
        decklistKey: printingKey,
        originalKey: entry.key,
        name: card.name,
        set: set,
        number: number,
        qty: qty,
        dfc: card.faces.length > 1,
        thumbnailUrl: card.thumbnailUrl,
        backThumbnailUrl: card.backThumbnailUrl,
        identity: card.identity,
        design: design,
        printThumbnailUrl: print?.thumbnailUrl,
        printBackThumbnailUrl: print?.backThumbnailUrl,
        explicitLang: entry.lang,
        // FT-084 : faces du design, faces Scryfall pour « Revenir ».
        large: [
          for (final f in card.faces)
            f.side == FaceSide.back && design.backPath == null
                ? f
                : CardFace(
                    side: f.side,
                    imageUrl: f.imageUrl,
                    source: CardFace.design,
                  ),
        ],
        printLarge: print?.faces ?? const [],
        details: (print ?? card).details,
      );
    }
    return PreviewCard(
      key: printingKey,
      decklistKey: entry.printKey,
      originalKey: printingKey,
      name: card.name,
      set: set,
      number: number,
      qty: qty,
      dfc: card.faces.length > 1,
      thumbnailUrl: card.thumbnailUrl,
      backThumbnailUrl: card.backThumbnailUrl,
      identity: card.identity,
      unknownFrame: card.illustration == null,
      missingDesign: entry.design,
      lang: lang,
      explicitLang: entry.lang,
      fallback: fallback,
      lowRes: card.lowRes,
      printedName: card.printedName,
      large: card.faces,
      details: card.details,
    );
  }

  /// « Retour » : Repos, avec le texte (réécrit ou non) conservé.
  void closePreview() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        preview: null,
        importNotice: null,
        deckExport: null,
      ),
    );
  }

  // --- Jetons mobile (FT-048) ------------------------------------------------

  /// Sous-écran Jetons de l'Aperçu ; no-op hors `preview`.
  void openTokens() => _setTokensOpen(true);

  void closeTokens() => _setTokensOpen(false);

  void _setTokensOpen(bool open) {
    final p = state.preview;
    if (p == null || state.phase != ForgePhase.preview) return;
    emit(state.copyWith(preview: p.copyWith(tokensOpen: open)));
  }

  /// Ouvre le panneau d'impressions d'une carte ; charge le catalogue à la
  /// demande (anglais d'abord), une fois par `oracle_id` et par session.
  Future<void> openCard(CardKey key) => _openGroup(key);

  /// Ouvre le groupe [key] ; [copy] : l'exemplaire ouvert (FT-122), dont le
  /// message « Annuler » survit à la navigation dans la même carte.
  Future<void> _openGroup(
    CardKey key, {
    CopyRef? copy,
    bool keepUndo = false,
  }) async {
    final preview = state.preview;
    if (preview == null) return;
    final card = preview.cardFor(key);
    final oracle = card?.identity;
    if (card == null || oracle == null) return;
    // FT-124 : les filtres suivent les exemplaires d'une même carte.
    final filters =
        preview.open != null && preview.openCard?.groupId == card.groupId
        ? preview.filters
        : ArtFilters.none;
    if (preview.catalogs.containsKey(oracle)) {
      emit(
        state.copyWith(
          preview: preview.copyWith(
            open: key,
            openCopy: copy,
            printings: PrintingsLoad.ready,
            backPicker: null,
            undo: keepUndo ? preview.undo : null,
            filters: filters,
          ),
        ),
      );
      await _loadOpenLanguages();
      return;
    }
    emit(
      state.copyWith(
        preview: preview.copyWith(
          open: key,
          openCopy: copy,
          printings: PrintingsLoad.loading,
          backPicker: null,
          undo: keepUndo ? preview.undo : null,
          filters: filters,
        ),
      ),
    );
    await Future.wait([_loadPrintings(oracle), _loadOpenLanguages()]);
  }

  // --- Images Gatherer dans l'Aperçu (FT-082) -------------------------------

  /// Impressions de la bande vérifiées sur Gatherer à l'ouverture d'une carte.
  static const int _bandScans = 30;

  /// Impressions × langues en cours de vérification.
  final Set<String> _scanLoads = {};

  /// [cards] sans « basse déf. » quand leur impression × langue est connue
  /// nette : une reconstruction ne fait pas clignoter le repère.
  List<PreviewCard> _sharpCards(List<PreviewCard> cards) {
    final p = state.preview;
    if (p == null || p.sharp.isEmpty) return cards;
    return _sharpIn(p, cards);
  }

  static _ScanAsk _askOf(Printing p) => (
    set: p.set,
    number: p.number,
    lang: p.lang,
    name: p.name,
    printedName: p.printedName,
    twoSided: p.backThumbnailUrl != null,
    lowRes: p.lowRes,
  );

  /// Cartes de l'Aperçu hors anglais en basse définition (hors designs et
  /// replis).
  Future<void> _checkCardScans() {
    final p = state.preview;
    if (p == null) return Future.value();
    return _checkScans([
      for (final c in p.cards)
        if (c.design == null && !c.fallback)
          (
            set: c.set,
            number: c.number,
            lang: c.lang.code,
            name: c.name,
            printedName: c.printedName,
            twoSided: c.dfc,
            lowRes: c.lowRes,
          ),
    ]);
  }

  /// Demande à Gatherer, en arrière-plan, les impressions × langues hors
  /// anglais en basse définition ; une image trouvée retire leur « basse
  /// déf. » (tuiles, menu Langue, bande). Rien ne bloque l'Aperçu ; une
  /// erreur laisse le repère.
  Future<void> _checkScans(Iterable<_ScanAsk> asks) async {
    final scans = _game.scans;
    if (scans == null) return;
    await Future.wait([
      for (final a in asks)
        if (a.lowRes && a.lang != CardLanguage.en.code) _checkScan(scans, a),
    ]);
  }

  Future<void> _checkScan(ScanSource scans, _ScanAsk a) async {
    final language = CardLanguage.fromCode(a.lang);
    if (language == null) return;
    final key = PreviewState.sharpKey(a.set, a.number, a.lang);
    if (state.preview?.sharp.contains(key) != false) return;
    if (!_scanLoads.add(key)) return;
    try {
      final scan = await scans.scan(
        set: a.set.toLowerCase(),
        number: a.number,
        language: language,
        name: a.name,
        printedName: a.printedName,
        twoSided: a.twoSided,
      );
      if (scan == null || (a.twoSided && scan.back == null)) return;
      final q = state.preview;
      if (isClosed || q == null) return;
      final next = q.copyWith(
        sharp: {...q.sharp, key},
        scans: {...q.scans, key: scan},
      );
      emit(
        state.copyWith(
          preview: next.copyWith(cards: _sharpIn(next, next.cards)),
        ),
      );
    } on Object {
      // Le repère reste ; on retentera à la prochaine construction.
    } finally {
      _scanLoads.remove(key);
    }
  }

  static List<PreviewCard> _sharpIn(
    PreviewState p,
    List<PreviewCard> cards,
  ) => [
    for (final c in cards)
      c.lowRes && p.isSharp(c.set, c.number, c.lang.code)
          ? c.sharpened(
              scan:
                  p.scans[PreviewState.sharpKey(c.set, c.number, c.lang.code)],
            )
          : c,
  ];

  // --- Langue par carte (FT-080) -------------------------------------------

  /// Recherches en vol (langues d'une impression, impressions d'une langue).
  final Set<String> _languageLoads = {};

  /// Charge, pour le groupe ouvert, les langues de son impression (menu,
  /// « seule langue ») et, hors anglais, les impressions de la carte dans sa
  /// langue (repères de bande, autre impression). Une fois par session.
  Future<void> _loadOpenLanguages() async {
    final p = state.preview;
    final card = p?.openCard;
    final lang = p?.openLanguage;
    if (p == null || card == null || lang == null) return;
    final oracle = card.identity;
    await Future.wait([
      _loadPrintLanguages(card.set, card.number),
      if (oracle != null && lang != CardLanguage.en)
        _loadLanguagePrintings(oracle, lang),
    ]);
  }

  Future<void> _loadPrintLanguages(String set, String number) async {
    final key = CardKey('$set-$number');
    if (state.preview?.printLanguages.containsKey(key) != false) return;
    if (!_languageLoads.add('print/$key')) return;
    try {
      final printings = await _printingsGateway.printLanguages(set, number);
      final q = state.preview;
      if (isClosed || q == null) return;
      emit(
        state.copyWith(
          preview: q.copyWith(
            printLanguages: {
              ...q.printLanguages,
              key: printLanguagesOf(printings),
            },
            printLanguagesFailed: {...q.printLanguagesFailed}..remove(key),
          ),
        ),
      );
      unawaited(_checkScans(printings.map(_askOf)));
    } on SourceError {
      final q = state.preview;
      if (isClosed || q == null) return;
      emit(
        state.copyWith(
          preview: q.copyWith(
            printLanguagesFailed: {...q.printLanguagesFailed, key},
          ),
        ),
      );
    } finally {
      _languageLoads.remove('print/$key');
    }
  }

  Future<void> _loadLanguagePrintings(
    String oracle,
    CardLanguage language,
  ) async {
    final key = PreviewState.languageKey(oracle, language);
    if (state.preview?.languagePrintings.containsKey(key) != false) return;
    if (!_languageLoads.add('lang/$key')) return;
    try {
      final printings = await _printingsGateway.printingsIn(oracle, language);
      final q = state.preview;
      if (isClosed || q == null) return;
      emit(
        state.copyWith(
          preview: q.copyWith(
            languagePrintings: {...q.languagePrintings, key: printings},
          ),
        ),
      );
      // FT-082 : la bande, 30 impressions au plus (Plaines, Forêt…).
      unawaited(_checkScans(printings.take(_bandScans).map(_askOf)));
    } on SourceError {
      // Pas de repère : la bande reste utilisable, on retentera à la
      // prochaine ouverture.
    } finally {
      _languageLoads.remove('lang/$key');
    }
  }

  /// « Réessayer » du menu des langues.
  Future<void> retryLanguages() async {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null) return;
    emit(
      state.copyWith(
        preview: p.copyWith(
          printLanguagesFailed: {...p.printLanguagesFailed}
            ..remove(card.printKey),
        ),
      ),
    );
    await _loadOpenLanguages();
  }

  /// Sélecteur « Langue » (FT-080) : [language] s'écrit `[xx]` sur les
  /// lignes du groupe ouvert, même égale à la préférence ; `null` (« Langue
  /// préférée ») retire le suffixe. Deux groupes de même impression et même
  /// langue fusionnent (FT-065). Le groupe reste ouvert.
  Future<void> setGroupLanguage(CardLanguage? language) async {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || state.phase != ForgePhase.preview) {
      return;
    }
    if (p.openLanguage == null || card.explicitLang == language) return;
    final ref = p.openCopyRef;
    final slots = p.slotsOf(card.groupId);
    if (ref != null && ref.groupId == card.groupId && slots.length > 1) {
      // FT-122 : la langue de l'exemplaire ouvert seul ; il garde sa place.
      final moved = card.withExplicitLang(language);
      final art = CopyArt.of(moved);
      final existing = p.groupForArt(card.groupId, art);
      final groups = <PreviewCard>[];
      for (final g in p.groupOf(card.groupId)) {
        if (g.key == card.key) {
          if (g.qty > 1) groups.add(g.withQty(g.qty - 1));
        } else if (existing != null && g.key == existing.key) {
          groups.add(g.withQty(g.qty + 1));
        } else {
          groups.add(g);
        }
      }
      if (existing == null) groups.add(moved.withQty(1));
      _writeGroups(
        p,
        card,
        groups,
        open: existing?.key ?? card.key,
        slots: CopySlots.assign(slots, ref.index, art),
      );
    } else {
      final groups = [
        for (final g in p.groupOf(card.groupId))
          g.key == card.key ? g.withExplicitLang(language) : g,
      ];
      final merged = <PreviewCard>[];
      var target = card.key;
      for (final g in groups) {
        final i = merged.indexWhere(
          (m) =>
              m.design == null &&
              g.design == null &&
              m.missingDesign == g.missingDesign &&
              m.printKey == g.printKey &&
              m.explicitLang == g.explicitLang,
        );
        if (i < 0) {
          merged.add(g);
        } else {
          if (g.key == card.key) target = merged[i].key;
          merged[i] = merged[i].withQty(merged[i].qty + g.qty);
        }
      }
      _writeGroups(p, card, merged, open: target);
    }
    final ok = await _rebuildCards(
      preferred: state.settings.preferredLanguage,
      reresolve: true,
    );
    final q = state.preview;
    if (!ok || isClosed || q == null) return;
    // Le groupe rouvert : même impression, langue choisie.
    final reopened = q.cards
        .where(
          (c) =>
              c.groupId == card.groupId &&
              c.printKey == card.printKey &&
              c.explicitLang == language,
        )
        .firstOrNull;
    if (reopened != null && reopened.key != q.open) {
      emit(state.copyWith(preview: q.copyWith(open: reopened.key)));
    }
    await _loadOpenLanguages();
  }

  Future<void> retryPrintings() async {
    final oracle = state.preview?.openCard?.identity;
    if (oracle == null) return;
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(printings: PrintingsLoad.loading),
      ),
    );
    await _loadPrintings(oracle);
  }

  Future<void> _loadPrintings(String oracle) async {
    List<Printing> printings;
    try {
      printings = await _printingsGateway.printings(
        oracle,
        multilingual: false,
      );
    } on SourceError {
      if (isClosed || state.preview == null) return;
      emit(
        state.copyWith(
          preview: state.preview!.copyWith(printings: PrintingsLoad.failed),
        ),
      );
      return;
    }
    if (isClosed || state.preview == null) return;
    final p = state.preview!;
    emit(
      state.copyWith(
        preview: p.copyWith(
          catalogs: {...p.catalogs, oracle: printings},
          // Si l'utilisateur a déjà fermé le panneau, on garde juste le mémo.
          printings: p.open == null ? p.printings : PrintingsLoad.ready,
        ),
      ),
    );
  }

  // --- Vue grande carte (FT-084, maquette refs/agrandir, approche 2) -------

  /// Ouvre la vue sur la tuile [key], sur la face qu'elle montre ; rien si
  /// la tuile n'est pas agrandissable.
  void openZoom(CardKey key) {
    final p = state.preview;
    if (p == null || !p.zoomStops.contains(key)) return;
    _emitPreview(
      p.copyWith(
        zoom: ZoomSession(
          mode: ZoomMode.cards,
          card: key,
          face: p.flipped.contains(key) ? FaceSide.back : FaceSide.front,
        ),
      ),
    );
  }

  /// Ouvre la vue sur l'impression [variant] de la bande ouverte, sans
  /// l'appliquer.
  void openZoomPrinting(CardKey variant) {
    final p = state.preview;
    final open = p?.open;
    if (p == null || open == null) return;
    if (!p.zoomPrintings.any((v) => v.key == variant)) return;
    _emitPreview(
      p.copyWith(
        zoom: ZoomSession(
          mode: ZoomMode.printings,
          card: open,
          variant: variant,
        ),
      ),
    );
  }

  /// Carte (ou impression) voisine, sans boucle.
  void zoomStep(int delta) {
    final p = state.preview;
    final z = p?.zoom;
    if (p == null || z == null) return;
    switch (z.mode) {
      case ZoomMode.cards:
        final stops = p.zoomStops;
        final i = stops.indexOf(z.card) + delta;
        if (i < 0 || i >= stops.length) return;
        final next = stops[i];
        _emitPreview(
          p.copyWith(
            zoom: z.copyWith(
              card: next,
              face: p.flipped.contains(next) ? FaceSide.back : FaceSide.front,
            ),
          ),
        );
      case ZoomMode.printings:
        final stops = p.zoomPrintings;
        final i = stops.indexWhere((v) => v.key == z.variant) + delta;
        if (i < 0 || i >= stops.length) return;
        _emitPreview(
          p.copyWith(
            zoom: z.copyWith(variant: stops[i].key, face: FaceSide.front),
          ),
        );
    }
  }

  /// Face montrée par la vue ; en mode cartes, la tuile suit.
  void zoomFace(FaceSide side) {
    final p = state.preview;
    final z = p?.zoom;
    if (p == null || z == null || z.face == side) return;
    final flipped = z.mode == ZoomMode.cards
        ? (side == FaceSide.back
              ? {...p.flipped, z.card}
              : ({...p.flipped}..remove(z.card)))
        : p.flipped;
    _emitPreview(
      p.copyWith(
        zoom: z.copyWith(face: side),
        flipped: flipped,
      ),
    );
  }

  void closeZoom() {
    final p = state.preview;
    if (p == null || p.zoom == null) return;
    _emitPreview(p.copyWith(zoom: null));
  }

  /// Retourne la tuile [key] (FT-064) ; rien pour une carte à une face.
  void toggleFace(CardKey key) {
    final p = state.preview;
    final card = p?.cardFor(key);
    if (p == null || card == null) return;
    if (!card.dfc || card.backThumbnailUrl == null) return;
    final back = !p.flipped.contains(key);
    final z = p.zoom;
    _emitPreview(
      p.copyWith(
        flipped: back ? {...p.flipped, key} : ({...p.flipped}..remove(key)),
        zoom: z != null && z.mode == ZoomMode.cards && z.card == key
            ? z.copyWith(face: back ? FaceSide.back : FaceSide.front)
            : z,
      ),
    );
  }

  /// « Utiliser cette impression » : ferme la vue, puis comme un clic sur
  /// la vignette (« Appliquer à n sur N » compris).
  void useZoomedPrinting() {
    final variant = state.preview?.zoomVariant;
    if (variant == null) return;
    closeZoom();
    selectVariant(variant);
  }

  /// « Changer d'impression » : ferme la vue et ouvre le panneau de la carte
  /// montrée.
  Future<void> changeZoomedPrinting() async {
    final key = state.preview?.zoom?.card;
    if (key == null) return;
    closeZoom();
    await openCard(key);
  }

  void _emitPreview(PreviewState p) => emit(state.copyWith(preview: p));

  void closeCard() {
    final p = state.preview;
    if (p == null) return;
    emit(
      state.copyWith(
        preview: p.copyWith(
          open: null,
          openCopy: null,
          printings: PrintingsLoad.idle,
          // FT-124 : fermer le panneau retire les filtres.
          filters: ArtFilters.none,
        ),
      ),
    );
  }

  /// Choisir une impression : réécrit la ligne de decklist et met la tuile à
  /// jour. Immédiat, pas de validation.
  void selectVariant(ArtworkVariant variant) {
    final card = state.preview?.openCard;
    // FT-080 AC-0 : sa propre impression (toutes langues) ne change rien.
    if (card != null && card.design == null && variant.key == card.printKey) {
      return;
    }
    _selectVariant(variant);
    unawaited(_loadOpenLanguages());
    // FT-079 : une impression choisie pour un groupe non anglais est relue
    // dans sa langue (ou retombe en anglais).
    if (card == null ||
        state.preview?.tokens.any((t) => t.key == card.key) == true) {
      return;
    }
    final wanted = card.explicitLang ?? state.settings.preferredLanguage;
    if (wanted != CardLanguage.en && _languageLocalizer != null) {
      unawaited(
        _rebuildCards(
          preferred: state.settings.preferredLanguage,
          reresolve: true,
        ),
      );
    }
  }

  void _selectVariant(ArtworkVariant variant) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || variant.key == card.key) return;
    final updated = card.withPrinting(
      set: variant.set,
      number: variant.number,
      thumbnailUrl: variant.primary.thumbnailUrl,
      backThumbnailUrl: variant.primary.backThumbnailUrl,
      unknownFrame: variant.primary.illustration == null,
      large: variant.primary.faces,
      details: variant.primary.details,
    );
    if (p.tokens.any((t) => t.key == card.key) && p.openCopyRef == null) {
      // Un jeton ouvert en entier (mobile) : la section est réécrite avec sa
      // nouvelle impression, les dos choisis suivent la nouvelle clé
      // (FT-024) ; FT-113 AC-9 : le compteur répartit le jeton. FT-125 : un
      // exemplaire ouvert suit le chemin des cartes.
      _replaceToken(p, card.key, updated, count: p.applyTo);
      return;
    }
    final groups = p.groupOf(card.groupId);
    final n = p.applyTo;
    if (!_isToken(p, card.key) &&
        groups.length == 1 &&
        n == card.qty &&
        card.lineKeys.length == 1 &&
        card.design == null &&
        card.lang == CardLanguage.en) {
      // Le geste FT-009 : toutes les lignes de la carte changent d'impression.
      final text = rewriteDecklist(
        state.input.text ?? '',
        key: card.decklistKey,
        set: variant.set,
        number: variant.number,
        parser: _parser,
      );
      emit(
        state.copyWith(
          input: _inputWithText(state.input, text),
          preview: p.copyWith(
            cards: [for (final c in p.cards) c.key == card.key ? updated : c],
            open: updated.key,
            undo: null,
          ),
        ),
      );
      return;
    }
    // FT-065 : n exemplaires partent vers l'impression visée.
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: variant.key,
      count: n,
    );
    PreviewCard build(SplitGroup g) {
      final existing = groups.where((c) => c.key == g.key).firstOrNull;
      return (existing ?? updated).onOwnLine(g.qty);
    }

    final target = move.groups.firstWhere((g) => g.key == variant.key);
    _writeGroups(
      p,
      card,
      [for (final g in move.groups) build(g)],
      open: variant.key,
      // FT-122 : pas de message pour un exemplaire.
      undo: move.merged && p.openCopyRef == null
          ? PreviewUndo(
              kind: PreviewUndoKind.merged,
              name: card.name,
              qty: target.qty,
              code: cardCode(variant.set, variant.number),
              previousText: state.input.text ?? '',
              previous: p.copyWith(undo: null),
            )
          : null,
    );
  }

  // --- Exemplaires (FT-122) -------------------------------------------------

  /// Ouvre l'exemplaire [index] de la carte [groupId] : le panneau montre
  /// son art ; un clic sur une impression ne change que lui.
  Future<void> openCopy(String groupId, int index) async {
    final p = state.preview;
    if (p == null) return;
    final slots = p.slotsOf(groupId);
    if (index < 0 || index >= slots.length) return;
    final group = p.groupForArt(groupId, slots[index]);
    if (group == null) return;
    final same = p.openCopyRef?.groupId == groupId;
    // Les places réconciliées deviennent celles de la session.
    emit(
      state.copyWith(
        preview: p.copyWith(copySlots: {...p.copySlots, groupId: slots}),
      ),
    );
    await _openGroup(group.key, copy: CopyRef(groupId, index), keepUndo: same);
  }

  /// Desktop (FT-122) : ouvre le premier exemplaire qui porte le groupe
  /// [key] ; une carte à 1 exemplaire ou un jeton s'ouvre en entier.
  Future<void> openFirstCopy(CardKey key) async {
    final p = state.preview;
    final card = p?.cardFor(key);
    if (p == null || card == null) return;
    final slots = p.slotsOf(card.groupId);
    final index = slots.indexOf(CopyArt.of(card));
    if (index < 0) return openCard(key);
    await openCopy(card.groupId, index);
  }

  /// Exemplaire précédent (−1) ou suivant (+1) de la carte ouverte, en
  /// boucle.
  Future<void> stepCopy(int delta) async {
    final ref = state.preview?.openCopyRef;
    if (ref == null) return;
    final n = state.preview!.slotsOf(ref.groupId).length;
    if (n < 2) return;
    await openCopy(ref.groupId, (ref.index + delta) % n);
  }

  /// « Appliquer aux N exemplaires » : l'art de l'exemplaire ouvert pour
  /// tous.
  void applyToAllCopies() {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    _applyToAll(p, card, card, code: card.design?.name ?? card.code);
  }

  /// « Aux N » : [variant] pour tous les exemplaires de la carte ouverte.
  void applyVariantToAll(ArtworkVariant variant) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    final art = CopyArt(
      print: CardKey('${variant.set}-${variant.number}'),
      lang: card.explicitLang,
    );
    final target =
        p.groupForArt(card.groupId, art) ??
        card.withPrinting(
          set: variant.set,
          number: variant.number,
          thumbnailUrl: variant.primary.thumbnailUrl,
          backThumbnailUrl: variant.primary.backThumbnailUrl,
          unknownFrame: variant.primary.illustration == null,
          large: variant.primary.faces,
          details: variant.primary.details,
        );
    if (!_applyToAll(
      p,
      card,
      target,
      code: cardCode(variant.set, variant.number),
    )) {
      return;
    }
    unawaited(_loadOpenLanguages());
    final wanted = card.explicitLang ?? state.settings.preferredLanguage;
    if (wanted != CardLanguage.en && _languageLocalizer != null) {
      unawaited(
        _rebuildCards(
          preferred: state.settings.preferredLanguage,
          reresolve: true,
        ),
      );
    }
  }

  /// Tous les exemplaires de la carte de [card] sur l'art de [target] ;
  /// faux si rien ne change.
  bool _applyToAll(
    PreviewState p,
    PreviewCard card,
    PreviewCard target, {
    required String code,
  }) {
    final groupId = card.groupId;
    final slots = p.slotsOf(groupId);
    if (slots.length < 2) return false;
    final art = CopyArt.of(target);
    if (slots.every((a) => a == art)) return false;
    _writeGroups(
      p,
      card,
      [target.onOwnLine(slots.length)],
      open: target.key,
      slots: CopySlots.assignAll(slots, art),
      undo: PreviewUndo(
        kind: PreviewUndoKind.appliedToAll,
        name: card.name,
        qty: slots.length,
        code: code,
        previousText: state.input.text ?? '',
        previous: p.copyWith(undo: null),
      ),
    );
    return true;
  }

  /// FT-124 : « Pleine illustration ».
  void setFullArtFilter(bool on) => _setFilters((f) => f.copyWith(fullArt: on));

  /// FT-124 : extension [code] ; `null` retire le filtre.
  void setSetFilter(String? code) => _setFilters((f) => f.copyWith(set: code));

  /// FT-124 : artiste [name] ; `null` retire le filtre.
  void setArtistFilter(String? name) =>
      _setFilters((f) => f.copyWith(artist: name));

  /// FT-124 : « Tout retirer », « Retirer les filtres ».
  void clearFilters() => _setFilters((_) => ArtFilters.none);

  void _setFilters(ArtFilters Function(ArtFilters) change) {
    final p = state.preview;
    if (p == null || p.open == null) return;
    final next = change(p.filters);
    if (next == p.filters) return;
    emit(state.copyWith(preview: p.copyWith(filters: next)));
  }

  /// FT-123 : replie ou déplie [category] (toutes les cartes, jusqu'à la
  /// fermeture de l'app).
  void toggleCategory(ArtCategory category) {
    final collapsed = Set.of(state.collapsed);
    if (!collapsed.remove(category)) collapsed.add(category);
    emit(state.copyWith(collapsed: collapsed));
  }

  /// FT-123 : « Déjà appliqués » — l'art exact [art] (impression et langue,
  /// ou design) pour l'exemplaire ouvert seul.
  void applyArtToCopy(CopyArt art) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    if (CopyArt.of(card) == art) return;
    // Un art déjà porté : son groupe existe, un exemplaire le rejoint.
    final target = p.groupForArt(card.groupId, art);
    if (target == null) return;
    final groups = p.groupOf(card.groupId);
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: target.key,
      count: 1,
    );
    _writeGroups(p, card, [
      for (final g in move.groups)
        groups.firstWhere((c) => c.key == g.key).onOwnLine(g.qty),
    ], open: target.key);
    unawaited(_loadOpenLanguages());
  }

  /// FT-123 : « Aux N » sur un design perso.
  void applyDesignToAll(Design design) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    final target =
        p.groupForArt(card.groupId, CopyArt(design: design.id)) ??
        card.withDesign(design);
    _applyToAll(p, card, target, code: design.name);
  }

  /// Retourne l'exemplaire [ref] sur son verso (ou son recto).
  void toggleCopyFace(CopyRef ref) {
    final p = state.preview;
    if (p == null) return;
    final flipped = Set.of(p.flippedCopies);
    if (!flipped.remove(ref)) flipped.add(ref);
    emit(state.copyWith(preview: p.copyWith(flippedCopies: flipped)));
  }

  /// Dépôt d'une image sur un exemplaire de l'éventail (FT-122) : le
  /// cadrage vise cet exemplaire.
  Future<void> dropDesignOnCopy(CopyRef ref, String path) async {
    await openCopy(ref.groupId, ref.index);
    if (isClosed || state.preview?.openCopyRef != ref) return;
    await importDesign(path);
  }

  /// « Annuler » (FT-065) : la decklist et l'Aperçu d'avant la dernière
  /// fusion ou le dernier regroupement ; les catalogues chargés entre-temps
  /// restent.
  void undoPreview() {
    final p = state.preview;
    final undo = p?.undo;
    if (p == null || undo == null) return;
    emit(
      state.copyWith(
        input: _inputWithText(state.input, undo.previousText),
        settings: undo.previousLanguage == null
            ? state.settings
            : state.settings.copyWith(preferredLanguage: undo.previousLanguage),
        preview: undo.previous.copyWith(
          catalogs: p.catalogs,
          designs: p.designs,
          undo: null,
          zoom: null,
        ),
      ),
    );
  }

  void dismissUndo() {
    final p = state.preview;
    if (p == null || p.undo == null) return;
    emit(state.copyWith(preview: p.copyWith(undo: null)));
  }

  // --- Mes designs (FT-077, maquette refs/designs-perso) --------------------

  Future<List<Design>> _loadDesigns() async {
    final store = _designStore;
    if (store == null) return const [];
    try {
      return await store.load();
    } on Object {
      return const [];
    }
  }

  void _notice(DesignNotice notice) {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(notice: notice, crop: null)));
  }

  void dismissNotice() {
    final p = state.preview;
    if (p == null || p.notice == null) return;
    emit(state.copyWith(preview: p.copyWith(notice: null)));
  }

  /// La carte ouverte, si elle peut recevoir un design : une carte ou un
  /// jeton (FT-113) dont on connaît l'`oracle_id`.
  PreviewCard? _designTarget(PreviewState p) {
    final card = p.openCard;
    if (card == null || card.identity == null) return null;
    return card;
  }

  bool _isToken(PreviewState p, CardKey key) =>
      p.tokens.any((t) => t.key == key);

  /// FT-113 : remplace le jeton [from] par [updated] (design, impression ou
  /// retour à Scryfall) et réécrit la section ; les dos choisis suivent la
  /// nouvelle clé. Un autre jeton qui a déjà cette clé absorbe ses
  /// exemplaires. AC-9 : avec [count] < ses exemplaires, seuls [count]
  /// partent — un nouveau jeton placé avant l'original, qui garde le reste
  /// et ses dos.
  void _replaceToken(
    PreviewState p,
    CardKey from,
    PreviewCard updated, {
    PreviewUndo? undo,
    int? count,
  }) {
    final moved = p.tokenFor(from);
    if (moved == null) return;
    final to = updated.key;
    final target = to == from
        ? null
        : p.tokens.where((t) => t.key == to).firstOrNull;
    final n = (count ?? moved.card.qty).clamp(1, moved.card.qty);
    if (n < moved.card.qty && to != from) {
      final split = <PreviewToken>[];
      for (final t in p.tokens) {
        if (t.key == from) {
          if (target == null) {
            split.add(
              PreviewToken(
                card: updated.withQty(n),
                kind: moved.kind,
                enabled: moved.enabled,
                creators: moved.creators,
              ),
            );
          }
          split.add(t.copyWith(card: t.card.withQty(t.card.qty - n)));
        } else if (t.key == to) {
          split.add(t.copyWith(card: t.card.withQty(t.card.qty + n)));
        } else {
          split.add(t);
        }
      }
      _emitTokens(p.copyWith(tokens: split, open: to, undo: undo));
      return;
    }
    final tokens = <PreviewToken>[];
    for (final t in p.tokens) {
      if (t.key == from) {
        if (target == null) tokens.add(t.copyWith(card: updated));
      } else if (target != null && t.key == to) {
        tokens.add(
          t.copyWith(
            card: t.card.withQty(t.card.qty + moved.card.qty),
            enabled: t.enabled || moved.enabled,
          ),
        );
      } else {
        tokens.add(t);
      }
    }
    CardKey? remap(CardKey? k) => k == from ? to : k;
    final pins = <CardKey, CardKey?>{};
    for (final MapEntry(key: k, value: v) in p.tokenPins.entries) {
      final front = remap(k)!;
      final back = remap(v);
      if (back == front) continue;
      pins.putIfAbsent(front, () => back);
    }
    _emitTokens(
      p.copyWith(
        tokens: tokens,
        tokenPins: pins,
        open: p.open == from ? to : p.open,
        undo: undo,
      ),
    );
  }

  /// « Importer une image » : le sélecteur d'images ([fromFiles] : le
  /// navigateur de fichiers, mobile), puis le cadrage.
  Future<void> pickDesignImage({bool fromFiles = false}) async {
    final path = fromFiles
        ? await _pathPicker.pickImage(fromFiles: true)
        : await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    await importDesign(path);
  }

  /// Ouvre le cadrage de [path] pour la carte ouverte ; un fichier illisible
  /// est refusé avec un message.
  Future<void> importDesign(String path) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return;
    final card = _designTarget(p);
    if (card == null) return;
    final size = await store.measure(path);
    if (isClosed || state.preview == null) return;
    if (size == null) return _notice(DesignNotice.unreadable);
    final base = path.split(RegExp(r'[/\\]')).last;
    final dot = base.lastIndexOf('.');
    final suggested =
        card.missingDesign ??
        p.designs.uniqueName(dot > 0 ? base.substring(0, dot) : base);
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(
          notice: null,
          undo: null,
          crop: CropSession(
            sourcePath: path,
            frame: CropFrame.initial(size, format: _game.format),
            cardName: card.name,
            code: card.code,
            suggestedName: suggested,
            // FT-122 : une image manquante se répare pour tous les
            // exemplaires qui l'attendent ; sinon l'exemplaire ouvert.
            applyTo: card.missingDesign != null ? card.qty : p.applyTo,
            dfc: card.dfc,
            target: card.key,
          ),
        ),
      ),
    );
  }

  /// Dépôt d'une image sur une tuile (desktop) : la carte s'ouvre, le
  /// cadrage vise tous ses exemplaires.
  Future<void> dropDesignOn(CardKey key, String path) async {
    if (state.preview?.cardFor(key) == null) return;
    await openCard(key);
    if (isClosed) return;
    await importDesign(path);
  }

  /// Choisit le verso perso puis le cadre.
  Future<void> pickDesignBack() async {
    final path = await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    await importDesignBack(path);
  }

  /// Verso perso d'une carte double face, cadré à part.
  Future<void> importDesignBack(String path) async {
    final p = state.preview;
    final crop = p?.crop;
    final store = _designStore;
    if (p == null || crop == null || store == null) return;
    final size = await store.measure(path);
    if (isClosed || state.preview?.crop == null) return;
    if (size == null) return _notice(DesignNotice.unreadable);
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(
          crop: state.preview!.crop!.copyWith(
            back: CropSide(
              sourcePath: path,
              frame: CropFrame.initial(size, format: _game.format),
            ),
          ),
        ),
      ),
    );
  }

  /// Zoom / déplacement du cadre ([back] : celui du verso).
  void updateCrop(CropFrame frame, {bool back = false}) {
    final p = state.preview;
    final crop = p?.crop;
    if (p == null || crop == null) return;
    final next = !back
        ? crop.copyWith(frame: frame)
        : switch (crop.back) {
            final side? => crop.copyWith(
              back: CropSide(sourcePath: side.sourcePath, frame: frame),
            ),
            null => crop,
          };
    emit(state.copyWith(preview: p.copyWith(crop: next)));
  }

  void cancelCrop() {
    final p = state.preview;
    if (p == null || p.crop == null) return;
    emit(state.copyWith(preview: p.copyWith(crop: null)));
  }

  /// « Enregistrer et appliquer » : le design rejoint Mes designs et prend
  /// les exemplaires visés ; en remplacement, seules les images changent.
  /// Rend l'erreur de nom, sans rien changer.
  Future<DesignNameError?> confirmCrop(String name) async {
    final p = state.preview;
    final crop = p?.crop;
    final store = _designStore;
    if (p == null || crop == null || store == null) return null;
    final front = DesignSource(path: crop.sourcePath, rect: crop.frame.rect);
    final back = switch (crop.back) {
      final b? => DesignSource(path: b.sourcePath, rect: b.frame.rect),
      null => null,
    };
    if (crop.replacing case final old?) {
      final Design replaced;
      try {
        replaced = await store.replaceImage(old, front: front, back: back);
      } on Object {
        if (!isClosed) _notice(DesignNotice.saveFailed);
        return null;
      }
      if (isClosed || state.preview == null) return null;
      final q = state.preview!;
      emit(
        state.copyWith(
          preview: q.copyWith(
            designs: q.designs.replacing(old, replaced),
            cards: [
              for (final c in q.cards)
                c.design?.id == old.id ? c.withDesign(replaced) : c,
            ],
            // FT-113 : les jetons du deck ouvert suivent.
            tokens: [
              for (final t in q.tokens)
                t.card.design?.id == old.id
                    ? t.copyWith(card: t.card.withDesign(replaced))
                    : t,
            ],
            tokenPins: _remapPins(
              q.tokenPins,
              CardKey('perso-${old.id}'),
              CardKey('perso-${replaced.id}'),
            ),
            open: q.open == CardKey('perso-${old.id}')
                ? CardKey('perso-${replaced.id}')
                : q.open,
            crop: null,
          ),
        ),
      );
      return null;
    }
    final card = crop.target == null ? null : p.cardFor(crop.target!);
    final oracle = card?.identity;
    if (card == null || oracle == null) return null;
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final error = p.designs.nameError(trimmed);
    if (error != null) return error;
    final Design design;
    try {
      design = await store.add(
        name: trimmed,
        identity: oracle,
        cardName: card.name,
        front: front,
        back: back,
        game: _game.id,
      );
    } on Object {
      if (!isClosed) _notice(DesignNotice.saveFailed);
      return null;
    }
    if (isClosed || state.preview == null) return null;
    final q = state.preview!.copyWith(
      designs: state.preview!.designs.withDesign(design),
      crop: null,
    );
    final current = q.cardFor(card.key);
    if (current == null) {
      emit(state.copyWith(preview: q));
      return null;
    }
    _applyDesign(
      q,
      current,
      design,
      crop.applyTo,
      kind: PreviewUndoKind.designImported,
      previous: p.copyWith(crop: null, undo: null),
    );
    return null;
  }

  /// Un design proposé dans la bande : appliqué aux exemplaires du compteur.
  void selectDesign(Design design) {
    final p = state.preview;
    if (p == null) return;
    final card = _designTarget(p);
    if (card == null || card.design?.id == design.id) return;
    _applyDesign(
      p,
      card,
      design,
      p.applyTo,
      kind: PreviewUndoKind.designApplied,
      previous: p.copyWith(undo: null),
    );
  }

  void _applyDesign(
    PreviewState p,
    PreviewCard card,
    Design design,
    int count, {
    required PreviewUndoKind kind,
    required PreviewState previous,
  }) {
    final updated = card.withDesign(design);
    // FT-113 : un jeton ouvert en entier prend le design pour ses
    // exemplaires du compteur ; FT-125 : un exemplaire suit les cartes.
    if (_isToken(p, card.key) && p.openCopyRef == null) {
      return _replaceToken(
        p,
        card.key,
        updated,
        count: count,
        undo: PreviewUndo(
          kind: kind,
          name: design.name,
          qty: count.clamp(1, card.qty),
          code: card.code,
          previousText: state.input.text ?? '',
          previous: previous,
        ),
      );
    }
    final groups = p.groupOf(card.groupId);
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: updated.key,
      count: count,
    );
    final n = count.clamp(1, card.qty);
    // Maquette A3 : un nouveau groupe perso se place avant sa source.
    final ordered = List.of(move.groups);
    final created = ordered.indexWhere((g) => g.key == updated.key);
    final source = ordered.indexWhere((g) => g.key == card.key);
    if (!move.merged && created > 0 && source == created - 1) {
      ordered.insert(source, ordered.removeAt(created));
    }
    _writeGroups(
      p,
      card,
      [
        for (final g in ordered)
          (groups.where((c) => c.key == g.key).firstOrNull ?? updated)
              .onOwnLine(g.qty),
      ],
      open: updated.key,
      undo: PreviewUndo(
        kind: kind,
        name: design.name,
        qty: n,
        code: card.code,
        previousText: state.input.text ?? '',
        previous: previous,
      ),
    );
  }

  /// « Revenir à Scryfall » : les exemplaires du compteur reprennent
  /// l'impression de la ligne.
  void revertToScryfall() {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || card.design == null) return;
    final target = card.withoutDesign();
    if (_isToken(p, card.key) && p.openCopyRef == null) {
      return _replaceToken(p, card.key, target, count: p.applyTo);
    }
    final groups = p.groupOf(card.groupId);
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: target.key,
      count: p.applyTo,
    );
    _writeGroups(p, card, [
      for (final g in move.groups)
        (groups.where((c) => c.key == g.key).firstOrNull ?? target).onOwnLine(
          g.qty,
        ),
    ], open: target.key);
  }

  /// FT-099 « Garder CODE » : la ligne d'une image manquante perd son
  /// suffixe de design et garde son impression ; le panneau ne s'ouvre pas.
  void keepPrinting(CardKey key) {
    final p = state.preview;
    final card = p?.cardFor(key);
    if (p == null || card == null || card.missingDesign == null) return;
    if (_isToken(p, key)) {
      return _replaceToken(p, key, card.onOwnLine(card.qty, dropMissing: true));
    }
    _writeGroups(p, card, [
      for (final g in p.groupOf(card.groupId))
        g.onOwnLine(g.qty, dropMissing: g.key == card.key),
    ], open: p.open);
  }

  /// Renomme un design et ses suffixes dans le deck ouvert ; rend l'erreur
  /// de nom sans rien changer.
  Future<DesignNameError?> renameDesign(Design design, String name) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return null;
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final error = p.designs.nameError(trimmed, except: design);
    if (error != null) return error;
    final Design renamed;
    try {
      renamed = await store.rename(design, trimmed);
    } on Object {
      if (!isClosed) _notice(DesignNotice.saveFailed);
      return null;
    }
    if (isClosed || state.preview == null) return null;
    final q = state.preview!;
    emit(
      state.copyWith(
        input: _inputWithText(
          state.input,
          rewriteDesignName(
            state.input.text ?? '',
            from: design.name,
            to: renamed.name,
          ),
        ),
        preview: q.copyWith(
          designs: q.designs.replacing(design, renamed),
          cards: [
            for (final c in q.cards)
              c.design?.id == design.id ? c.withDesign(renamed) : c,
          ],
          tokens: [
            for (final t in q.tokens)
              t.card.design?.id == design.id
                  ? t.copyWith(card: t.card.withDesign(renamed))
                  : t,
          ],
        ),
      ),
    );
    return null;
  }

  /// « Remplacer l'image… » : cadrage d'une nouvelle image pour [design].
  Future<void> replaceDesignImage(Design design, String path) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return;
    final size = await store.measure(path);
    if (isClosed || state.preview == null) return;
    if (size == null) return _notice(DesignNotice.unreadable);
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(
          notice: null,
          crop: CropSession(
            sourcePath: path,
            frame: CropFrame.initial(size, format: _game.format),
            cardName: design.cardName,
            code: '',
            suggestedName: design.name,
            applyTo: p.designUsage(design),
            dfc: design.backPath != null,
            replacing: design,
          ),
        ),
      ),
    );
  }

  /// Choisit l'image de remplacement puis ouvre son cadrage.
  Future<void> pickReplacementImage(Design design) async {
    final path = await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    await replaceDesignImage(design, path);
  }

  /// Supprime un design de Mes designs ; ses exemplaires dans le deck ouvert
  /// reviennent à l'impression Scryfall de leur ligne.
  Future<void> deleteDesign(Design design) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return;
    try {
      await store.remove(design);
    } on Object {
      if (!isClosed) _notice(DesignNotice.saveFailed);
      return;
    }
    if (isClosed || state.preview == null) return;
    final q = state.preview!;
    final key = CardKey('perso-${design.id}');
    final reverted = _groupCards([
      for (final c in q.cards)
        c.design?.id == design.id ? c.withoutDesign() : c,
    ]);
    // FT-113 : ses jetons reviennent à leur impression (fusionnés s'ils la
    // partagent avec un autre jeton).
    final tokenKey = q.tokens
        .where((t) => t.card.design?.id == design.id)
        .firstOrNull
        ?.card
        .printKey;
    final tokens = <CardKey, PreviewToken>{};
    for (final t in q.tokens) {
      final next = t.card.design?.id == design.id
          ? t.copyWith(card: t.card.withoutDesign())
          : t;
      tokens.update(
        next.key,
        (o) => o.copyWith(
          card: o.card.withQty(o.card.qty + next.card.qty),
          enabled: o.enabled || next.enabled,
        ),
        ifAbsent: () => next,
      );
    }
    emit(
      state.copyWith(
        input: _inputWithText(
          state.input,
          rewriteDesignName(state.input.text ?? '', from: design.name),
        ),
        preview: q.copyWith(
          designs: q.designs.without(design),
          cards: reverted,
          tokens: tokens.values.toList(),
          tokenPins: tokenKey == null
              ? q.tokenPins
              : _remapPins(q.tokenPins, key, tokenKey),
          open: q.open == key
              ? (tokenKey != null && _isToken(q, key)
                    ? tokenKey
                    : reverted
                          .where((c) => c.groupId == q.openCard?.groupId)
                          .firstOrNull
                          ?.key)
              : q.open,
          undo: null,
        ),
      ),
    );
  }

  /// Remplace les groupes de la carte de [card] par [cards], à leur place
  /// dans la grille, et réécrit leurs lignes (FT-065).
  void _writeGroups(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    PreviewUndo? undo,
    List<CopyArt>? slots,
  }) {
    if (_isToken(p, card.key)) {
      return _writeTokenGroups(
        p,
        card,
        groups,
        open: open,
        undo: undo,
        slots: slots,
      );
    }
    final old = p.groupOf(card.groupId);
    // FT-122 : les places des exemplaires suivent, et les lignes s'écrivent
    // dans l'ordre d'apparition des arts dans l'éventail.
    final placed = _placeCopies(p, card, groups, open: open, slots: slots);
    final cards = placed.$1;
    final text = rewriteCardLines(
      state.input.text ?? '',
      parser: _parser,
      lineKeys: {for (final g in old) ...g.lineKeys},
      groups: [
        for (final c in cards)
          CardLine(
            qty: c.qty,
            set: c.set,
            number: c.number,
            design: c.design?.name ?? c.missingDesign,
            lang: c.explicitLang,
          ),
      ],
    );
    final first = p.cards.indexWhere((c) => c.groupId == card.groupId);
    final rest = [
      for (final c in p.cards)
        if (c.groupId != card.groupId) c,
    ];
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: p.copyWith(
          cards: [...rest.sublist(0, first), ...cards, ...rest.sublist(first)],
          open: open,
          undo: undo,
          copySlots: placed.$2,
        ),
      ),
    );
  }

  /// FT-125 : [_writeGroups] pour un jeton — les arts [groups] du jeton de
  /// [card] remplacent les siens dans la liste des jetons (case, nature et
  /// créateurs gardés ; un nouvel art prend ceux de [card]), à sa place ;
  /// un dos choisi suit un art qui disparaît au profit d'un seul nouveau.
  void _writeTokenGroups(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    PreviewUndo? undo,
    List<CopyArt>? slots,
  }) {
    final groupId = card.groupId;
    final source = p.tokenFor(card.key)!;
    final placed = _placeCopies(p, card, groups, open: open, slots: slots);
    final own = [
      for (final c in placed.$1)
        switch (p.tokenFor(c.key)) {
          final t? when t.card.groupId == groupId => t.copyWith(card: c),
          _ => PreviewToken(
            card: c,
            kind: source.kind,
            enabled: source.enabled,
            creators: source.creators,
          ),
        },
    ];
    final first = p.tokens.indexWhere((t) => t.card.groupId == groupId);
    final rest = [
      for (final t in p.tokens)
        if (t.card.groupId != groupId) t,
    ];
    final tokens = [...rest.sublist(0, first), ...own, ...rest.sublist(first)];
    final before = {
      for (final t in p.tokens)
        if (t.card.groupId == groupId) t.key,
    };
    final after = {for (final t in own) t.key};
    final gone = before.difference(after);
    final created = after.difference(before);
    final keys = {for (final t in tokens) t.key};
    CardKey? remap(CardKey? k) =>
        k != null && gone.contains(k) && created.length == 1
        ? created.single
        : k;
    final pins = <CardKey, CardKey?>{};
    for (final MapEntry(key: k, value: v) in p.tokenPins.entries) {
      final front = remap(k)!;
      final back = remap(v);
      if (back == front || !keys.contains(front)) continue;
      if (back != null && !keys.contains(back)) continue;
      pins.putIfAbsent(front, () => back);
    }
    _emitTokens(
      p.copyWith(
        tokens: tokens,
        tokenPins: pins,
        open: open,
        undo: undo,
        copySlots: placed.$2,
      ),
    );
  }

  /// Les groupes [groups] de la carte de [card] rangés dans l'ordre des
  /// places, et les places de la session (FT-122). Sans [slots], un
  /// exemplaire ouvert qui a changé d'art (un exemplaire de moins sur son
  /// art, un de plus sur celui de [open]) prend sa nouvelle place.
  (List<PreviewCard>, Map<String, List<CopyArt>>) _placeCopies(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    List<CopyArt>? slots,
  }) {
    final groupId = card.groupId;
    final lines = PreviewState.copyArts(groups);
    final total = lines.fold(0, (sum, l) => sum + l.qty);
    if (total < 2) {
      return (groups, {...p.copySlots}..remove(groupId));
    }
    var next = slots;
    if (next == null) {
      next = p.slotsOf(groupId);
      final ref = p.openCopyRef;
      final target = open == null
          ? null
          : groups.where((g) => g.key == open).firstOrNull;
      if (ref != null && ref.groupId == groupId && target != null) {
        if (ref.index < next.length) {
          final from = next[ref.index];
          final to = CopyArt.of(target);
          int count(List<CopyCount<CopyArt>> l, CopyArt a) =>
              l.where((x) => x.art == a).fold(0, (s, x) => s + x.qty);
          final before = CopySlots.lines(next);
          if (from != to &&
              count(lines, to) == count(before, to) + 1 &&
              count(lines, from) == count(before, from) - 1) {
            next = CopySlots.assign(next, ref.index, to);
          }
        }
      }
    }
    next = CopySlots.reconcile(next, lines);
    final order = [for (final l in CopySlots.lines(next)) l.art];
    final ordered = List.of(groups)
      ..sort(
        (a, b) => order
            .indexOf(CopyArt.of(a))
            .compareTo(order.indexOf(CopyArt.of(b))),
      );
    return (ordered, {...p.copySlots, groupId: next});
  }

  static DecklistInput _inputWithText(DecklistInput input, String text) =>
      switch (input) {
        FileDecklist(:final name) => FileDecklist(name: name, text: text),
        PastedDecklist() || NoDecklist() => PastedDecklist(text),
      };

  /// Même carte d'erreur que le pipeline (FT-003 / FT-007).
  ForgeFailure _mapSourceError(SourceError e) => switch (e) {
    SourceNetworkError(:final attempts, :final timeoutSeconds) =>
      SourceUnreachable(
        attempts: attempts,
        timeoutSeconds: timeoutSeconds,
        source: _game.sourceName,
        host: _game.sourceHost,
      ),
    SourceRejected() => SourceUnreachable(
      attempts: 1,
      timeoutSeconds: 30,
      source: _game.sourceName,
      host: _game.sourceHost,
    ),
  };

  // --- Réglages -----------------------------------------------------------

  /// Langue d'affichage choisie dans les Réglages (FT-130) : enregistrée
  /// (EN-004) ; le reste de l'état ne bouge pas (I4).
  void setDisplayLanguage(DisplayLanguage language) {
    if (state.settings.displayLanguage == language) return;
    emit(
      state.copyWith(
        settings: state.settings.copyWith(displayLanguage: language),
      ),
    );
  }

  void openSettings() {
    if (state.phase == ForgePhase.running) return;
    emit(state.copyWith(settingsOpen: true));
  }

  void closeSettings() => emit(state.copyWith(settingsOpen: false));

  /// Planche de calibrage (FT-057) : une feuille recto-verso sans carte, aux
  /// cotes et aux repères du projet, écrite dans le dossier de sortie puis
  /// ouverte (desktop) ou partagée (mobile). L'imprimeur l'imprime, découpe un
  /// angle le long des repères et cale sa machine avant le tirage.
  Future<void> buildCalibrationSheet() async {
    if (state.calibration is CalibrationRunning) return;
    emit(state.copyWith(calibration: const CalibrationRunning()));
    final path = joinOutputPath(
      state.settings.outputDir,
      PrintPlanner.calibrationFileName,
    );
    try {
      await _pdfWriter.write(
        pdfPath: path,
        plan: PrintPlanner(
          format: _game.format,
          texts: strings.sheetTexts,
        ).calibrationPlan(state.settings.print),
      );
    } on Exception catch (e) {
      if (isClosed) return;
      emit(state.copyWith(calibration: CalibrationFailed('$e')));
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(calibration: CalibrationReady(path)));
    final sharer = _sharer;
    if (sharer != null) {
      await sharer.shareFiles([path]);
    } else {
      await _fileRevealer.open(path);
    }
  }

  Future<void> clearCache() async {
    await _cacheInspector.clear();
    final stats = await _cacheInspector.stats();
    if (isClosed) return;
    emit(state.copyWith(cache: stats));
  }

  Future<void> chooseOutputDir() async {
    final dir = await _pathPicker.pickDirectory();
    if (dir == null || isClosed) return;
    emit(state.copyWith(settings: state.settings.copyWith(outputDir: dir)));
  }

  @override
  Future<void> close() async {
    await _run?.cancel();
    return super.close();
  }

  // ---------------------------------------------------------------------
  // FT-121 : deck complet en ZIP (export, import).

  /// Lecture en cours : un « Annuler » la rend caduque.
  int _importToken = 0;

  /// Dépôt ou choix d'un deck `.zip` à l'accueil (E5) : lecture, plan, puis
  /// conflits (E6) ou application et Aperçu. Rien n'est écrit avant que le
  /// deck soit entièrement vérifié et les conflits tranchés.
  Future<void> loadArchive({
    required String name,
    required Uint8List bytes,
  }) async {
    final codec = _deckCodec;
    final store = _designStore;
    if (codec == null) return;
    if (state.phase != ForgePhase.idle && state.phase != ForgePhase.failed) {
      return;
    }
    final token = ++_importToken;
    bool stale() => token != _importToken || isClosed;
    emit(_leavingFailure(state).copyWith(deckImport: DeckImportReading(name)));
    final DeckArchive archive;
    try {
      archive = await codec.decode(bytes, games: games.toSet());
    } on DeckArchiveException catch (e) {
      if (!stale()) {
        emit(
          state.copyWith(
            deckImport: DeckImportFailed(
              name,
              error: e.error,
              names: e.names,
              back: e.back,
            ),
          ),
        );
      }
      return;
    } on Object {
      if (!stale()) {
        emit(
          state.copyWith(
            deckImport: DeckImportFailed(name, error: DeckArchiveError.notZip),
          ),
        );
      }
      return;
    }
    if (stale()) return;
    if (store == null) {
      emit(state.copyWith(deckImport: DeckImportFailed(name)));
      return;
    }
    final library = DesignLibrary(await _loadDesigns());
    if (stale()) return;
    final plan = await planDeckImport(archive, library, store);
    if (stale()) return;
    if (plan.conflicts.isNotEmpty) {
      emit(
        state.copyWith(deckImport: DeckImportConflicts(name, plan, library)),
      );
      return;
    }
    await _applyImport(name, plan, const {}, library, store);
  }

  /// « Importer le deck » du dialogue de conflit.
  Future<void> resolveImport(
    Map<String, ConflictResolution> resolutions,
  ) async {
    final status = state.deckImport;
    final store = _designStore;
    if (status is! DeckImportConflicts || store == null) return;
    await _applyImport(
      status.fileName,
      status.plan,
      resolutions,
      status.library,
      store,
    );
  }

  Future<void> _applyImport(
    String name,
    DeckImportPlan plan,
    Map<String, ConflictResolution> resolutions,
    DesignLibrary library,
    DesignStore store,
  ) async {
    final DeckImportResult result;
    try {
      result = await applyDeckImport(plan, resolutions, library, store);
    } on Object {
      if (!isClosed) emit(state.copyWith(deckImport: DeckImportFailed(name)));
      return;
    }
    if (isClosed) return;
    final from = _game.id;
    // E5c : bascule sur le jeu du deck, retenue comme au sélecteur.
    selectGame(result.game);
    final switched = _game.id != from;
    loadFile(name: name, text: result.decklist);
    emit(state.copyWith(deckImport: null));
    await openPreview();
    if (isClosed || state.phase != ForgePhase.preview) return;
    emit(
      state.copyWith(
        importNotice: DeckImportNotice(
          added: result.added.length,
          replaced: result.replaced.length,
          switchedFrom: switched ? from : null,
          game: switched ? _game.id : null,
        ),
      ),
    );
  }

  /// « Annuler » de la lecture ou « Annuler l'import » du dialogue : rien
  /// n'est écrit.
  void cancelImport() {
    _importToken++;
    if (state.deckImport != null) emit(state.copyWith(deckImport: null));
  }

  void dismissImportNotice() {
    if (state.importNotice != null) emit(state.copyWith(importNotice: null));
  }

  /// Cartes de la decklist [text] (quantités), comme le résumé du run.
  int _cardCount(String text) =>
      _parser.parse(text).entries.fold(0, (sum, e) => sum + e.qty);

  /// « Exporter le deck (.zip) » (E1, E2) ; refusé si un design cité manque
  /// à Mes designs (E7d) ; fenêtre d'enregistrement annulée : rien.
  Future<void> exportDeck() async {
    final codec = _deckCodec;
    final saver = _deckSaver;
    final store = _designStore;
    final text = state.input.text;
    if (codec == null ||
        saver == null ||
        store == null ||
        text == null ||
        state.deckExport is DeckExportRunning) {
      return;
    }
    emit(state.copyWith(deckExport: const DeckExportRunning()));
    final library =
        state.preview?.designs ?? DesignLibrary(await _loadDesigns());
    try {
      final deck = await collectDeckArchive(
        decklist: text,
        game: _game.id,
        library: library,
        store: store,
        app: _appVersion,
        createdAt: _now(),
      );
      final bytes = await codec.encode(deck);
      final name = '${state.input.baseName}.$deckArchiveExtension';
      final path = await saver.save(
        name: name,
        bytes: bytes,
        mimeType: deckArchiveMimeType,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          deckExport: path == null
              ? null
              : DeckExportDone(
                  fileName: path.split(RegExp(r'[/\\]')).last,
                  path: path,
                  cards: _cardCount(text),
                  designs: deck.designs.length,
                  bytes: bytes.length,
                ),
        ),
      );
    } on DeckArchiveException catch (e) {
      if (!isClosed) {
        emit(state.copyWith(deckExport: DeckExportRefused(e.names)));
      }
    } on Object catch (e) {
      if (!isClosed) emit(state.copyWith(deckExport: DeckExportFailed('$e')));
    }
  }

  /// « Enregistrer / Télécharger la decklist (.txt) » : le texte que copie
  /// « Copier la decklist ».
  Future<void> saveDecklistText() async {
    final saver = _deckSaver;
    final text = state.input.text;
    if (saver == null || text == null) return;
    try {
      await saver.save(
        name: '${state.input.baseName}.txt',
        bytes: Uint8List.fromList(utf8.encode(text)),
        mimeType: 'text/plain',
      );
    } on Object catch (e) {
      if (!isClosed) emit(state.copyWith(deckExport: DeckExportFailed('$e')));
    }
  }

  /// « Retirer le design » de l'export refusé : les cartes de l'Aperçu
  /// gardent leur impression (comme « Garder CODE », FT-099), puis les
  /// suffixes restants sont retirés du texte.
  void removeMissingDesigns() {
    final refused = state.deckExport;
    if (refused is! DeckExportRefused) return;
    final keys = {for (final n in refused.names) DesignLibrary.normalize(n)};
    while (true) {
      final key = state.preview?.cards
          .where(
            (c) =>
                c.missingDesign != null &&
                keys.contains(DesignLibrary.normalize(c.missingDesign!)),
          )
          .firstOrNull
          ?.key;
      if (key == null) break;
      final before = state;
      keepPrinting(key);
      if (identical(before, state)) break;
    }
    var text = state.input.text ?? '';
    for (final n in refused.names) {
      text = rewriteDesignName(text, from: n);
    }
    emit(
      state.copyWith(
        input: text == (state.input.text ?? '')
            ? null
            : _inputWithText(state.input, text),
        deckExport: null,
      ),
    );
  }

  /// « Révéler dans le Finder » du ZIP exporté (desktop).
  Future<void> revealExport() async {
    final done = state.deckExport;
    if (done is DeckExportDone) await _fileRevealer.reveal(done.path);
  }

  void dismissExport() {
    if (state.deckExport != null) emit(state.copyWith(deckExport: null));
  }
}

/// Une impression × langue à vérifier sur Gatherer (FT-082).
typedef _ScanAsk = ({
  String set,
  String number,
  String lang,
  String name,
  String? printedName,
  bool twoSided,
  bool lowRes,
});
