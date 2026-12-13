import 'dart:async';
import 'dart:typed_data';

import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/image_cache_naming.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_result.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/ports/card_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/design_store.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/data/magic/localized_card_gateway.dart';
import 'package:proxyforge/features/forge/domain/ports/scan_source.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';
import 'package:proxyforge/features/forge/domain/ports/pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/ports/text_writer.dart';
import 'package:proxyforge/features/forge/domain/ports/token_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/upscale_cache.dart';
import 'package:proxyforge/features/forge/domain/ports/upscale_runner.dart';
import 'package:proxyforge/features/forge/domain/ports/workspace.dart';

class FakeResolver implements CardResolver {
  FakeResolver({this.result, this.error});

  final ResolveResult? result;
  final Object? error;

  @override
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  }) async {
    onProgress?.call(entries.length, 1, 1);
    if (error != null) throw error!;
    return result!;
  }
}

/// Hit à partir du deuxième appel ; `gate` retient chaque fetch jusqu'à ce
/// que le test le libère.
class FakeCache implements ImageCache {
  FakeCache({this.error, this.gate});

  final Object? error;
  final Completer<void>? gate;
  int calls = 0;

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    calls++;
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    final suffix = face.side == FaceSide.back ? '-back' : '';
    return CachedImage(
      path: '/cache/${key.value}$suffix.png',
      fromCache: calls == 2,
    );
  }
}

class FakePdfWriter implements PdfWriter {
  FakePdfWriter({this.error});

  final Object? error;

  /// Un couple par écriture, dans l'ordre (FT-054 : un run peut en faire deux).
  final List<(String, PrintPlan)> written = [];

  int get writes => written.length;

  String? get pdfPath => written.isEmpty ? null : written.last.$1;

  PrintPlan? get plan => written.isEmpty ? null : written.last.$2;

  /// Images posées, dans l'ordre des emplacements, toutes écritures
  /// confondues (FT-095 : c'est là que se lit ce que la forge imprime).
  List<String> get images => [
    for (final (_, plan) in written)
      for (final page in plan.pages)
        for (final slot in page.slots) ?slot.imagePath,
  ];

  @override
  Future<PdfResult> write({
    required String pdfPath,
    required PrintPlan plan,
    PdfProgressCallback? onProgress,
  }) async {
    written.add((pdfPath, plan));
    if (error != null) throw error!;
    onProgress?.call(1, 1);
    return PdfResult(
      path: pdfPath,
      pageCount: plan.pageCount,
      bytes: 5678,
      duplexPages: plan.duplexPageCount,
    );
  }
}

class FakeWorkspace implements Workspace {
  FakeWorkspace({Set<String>? existing}) : existing = existing ?? {};

  final List<(String, String)> copies = [];
  final Set<String> existing;
  int disposed = 0;

  @override
  String get rawDir => '/work/raw';

  @override
  String get upscaledDir => '/work/upscaled';

  @override
  Future<void> copyIn(String sourcePath, String name) async =>
      copies.add((sourcePath, name));

  @override
  String upscaledPath(String name) => '/work/upscaled/$name';

  @override
  Future<bool> exists(String path) async => existing.contains(path);

  @override
  Future<void> dispose() async => disposed++;
}

class FakeWorkspaceFactory implements WorkspaceFactory {
  FakeWorkspaceFactory(this.workspace);

  final FakeWorkspace workspace;
  int created = 0;

  @override
  Future<Workspace> create() async {
    created++;
    return workspace;
  }
}

class FakeUpscaleProcess implements UpscaleProcess {
  FakeUpscaleProcess(UpscaleOutcome? immediate) {
    if (immediate != null) finish(immediate);
  }

  final _done = Completer<UpscaleOutcome>();
  final _progress = StreamController<UpscaleTick>();
  bool killed = false;

  @override
  Future<UpscaleOutcome> get done => _done.future;

  @override
  Stream<UpscaleTick> get progress => _progress.stream;

  /// Un tick de progression (FT-014).
  void tick(int done, double fraction) =>
      _progress.add(UpscaleTick(done: done, fraction: fraction));

  void finish(UpscaleOutcome outcome) {
    if (!_done.isCompleted) _done.complete(outcome);
    _progress.close();
  }

  @override
  Future<void> kill() async {
    killed = true;
    finish(const UpscaleKilled());
  }
}

/// `outcome == null` : le processus ne se termine que par `kill()`.
class FakeRunner implements UpscaleRunner {
  FakeRunner({this.outcome = const UpscaleSucceeded()});

  final UpscaleOutcome? outcome;
  final List<UpscaleJob> jobs = [];
  FakeUpscaleProcess? process;

  @override
  Future<UpscaleProcess> start(UpscaleJob job) async {
    jobs.add(job);
    return process = FakeUpscaleProcess(outcome);
  }
}

/// Cache d'upscale en mémoire (FT-018) : `entries` = chemins déjà en cache,
/// indexés par `<modèle>-x<facteur>/<fichier>` ; `store` enregistre et rend
/// `/ucache/<modèle>-x<facteur>/<fichier>`.
class FakeUpscaleCache implements UpscaleCache {
  FakeUpscaleCache({Map<String, String>? entries}) : entries = entries ?? {};

  final Map<String, String> entries;
  final List<String> lookups = [];
  final List<(String, String)> stores = [];

  /// Versions de moteur reçues par `lookup`/`store` (FT-035) — l'`id` reste
  /// indexé par modèle + facteur pour ne pas alourdir les assertions.
  final Set<String> engines = {};

  static String id(CardKey key, FaceSide side, String model, Scale scale) =>
      '$model-x${scale.factor}/${cacheFileName(key, side)}';

  @override
  Future<String?> lookup(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
  }) async {
    engines.add(engine);
    final k = id(key, side, model, scale);
    lookups.add(k);
    return entries[k];
  }

  @override
  Future<String> store(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
    required String sourcePath,
  }) async {
    engines.add(engine);
    final k = id(key, side, model, scale);
    final path = '/ucache/$k';
    stores.add((k, sourcePath));
    entries[k] = path;
    return path;
  }
}

class FakeTextWriter implements TextWriter {
  FakeTextWriter({this.error});

  final Object? error;
  final List<(String, String)> writes = [];

  @override
  Future<void> write(String path, String text) async {
    writes.add((path, text));
    if (error != null) throw error!;
  }
}

/// Résolveur de jetons scripté (FT-021) : rend toujours [tokens], enregistre
/// les parties et les exclusions reçues.
class FakeTokenResolver implements TokenResolver {
  FakeTokenResolver({this.tokens = const [], this.error});

  final List<ResolvedCard> tokens;
  final Object? error;
  final List<List<RelatedPart>> received = [];
  final List<Set<String>> excluded = [];

  @override
  Future<List<ResolvedCard>> resolve(
    List<RelatedPart> parts, {
    Set<String> excludeIdentities = const {},
  }) async {
    received.add(List.of(parts));
    excluded.add(Set.of(excludeIdentities));
    if (error != null) throw error!;
    return tokens;
  }
}

/// Mes designs en mémoire (FT-077) : `load` rend [designs] ; les écritures
/// sont enregistrées et donnent des ids `d<n>` / des dates `2026-11-<n>`
/// déterministes.
class FakeDesignStore implements DesignStore {
  FakeDesignStore({
    List<Design>? designs,
    Map<String, ImageSize>? sizes,
    this.error,
  }) : designs = designs ?? [],
       sizes = sizes ?? {};

  final List<Design> designs;

  /// Dimensions des fichiers « lisibles » ; tout autre chemin est illisible.
  final Map<String, ImageSize> sizes;

  /// Levée par toute écriture (disque plein, droits) ; modifiable en cours
  /// de test.
  Object? error;

  final List<(String, CropRect)> written = [];
  final List<String> removed = [];
  int loads = 0;
  int _next = 0;

  @override
  Future<List<Design>> load() async {
    loads++;
    return List.of(designs);
  }

  @override
  Future<ImageSize?> measure(String path) async => sizes[path];

  @override
  Future<Design> add({
    required String name,
    required String identity,
    required String cardName,
    required DesignSource front,
    DesignSource? back,
    GameId game = GameId.magic,
  }) async {
    if (error != null) throw error!;
    final id = 'd${++_next + designs.length}';
    final design = Design(
      id: id,
      name: name,
      identity: identity,
      cardName: cardName,
      createdAt: DateTime.utc(2026, 11, _next + designs.length),
      frontPath: '/designs/$id-front.png',
      backPath: back == null ? null : '/designs/$id-back.png',
      size: ImageSize(front.rect.width, front.rect.height),
      game: game,
    );
    written.add((front.path, front.rect));
    if (back != null) written.add((back.path, back.rect));
    designs.add(design);
    return design;
  }

  @override
  Future<Design> replaceImage(
    Design design, {
    required DesignSource front,
    DesignSource? back,
  }) async {
    if (error != null) throw error!;
    final id = 'd${++_next + designs.length}';
    final replaced = design.withImages(
      id: id,
      frontPath: '/designs/$id-front.png',
      backPath: back == null ? design.backPath : '/designs/$id-back.png',
      size: ImageSize(front.rect.width, front.rect.height),
    );
    written.add((front.path, front.rect));
    designs[designs.indexWhere((d) => d.id == design.id)] = replaced;
    return replaced;
  }

  @override
  Future<Design> rename(Design design, String name) async {
    if (error != null) throw error!;
    final renamed = design.renamed(name);
    designs[designs.indexWhere((d) => d.id == design.id)] = renamed;
    return renamed;
  }

  @override
  Future<void> remove(Design design) async {
    if (error != null) throw error!;
    removed.add(design.id);
    designs.removeWhere((d) => d.id == design.id);
  }

  /// Octets des images (FT-121) ; un chemin absent lève.
  final Map<String, Uint8List> images = {};

  @override
  Future<Uint8List> readImage(String path) async =>
      images[path] ?? (throw StateError('no image at $path'));

  @override
  Future<Design> addPng({
    required String name,
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  }) async {
    if (error != null) throw error!;
    final id = 'd${++_next + designs.length}';
    final design = Design(
      id: id,
      name: name,
      identity: identity,
      cardName: cardName,
      createdAt: DateTime.utc(2026, 12, _next),
      frontPath: '/designs/$id-front.png',
      backPath: back == null ? null : '/designs/$id-back.png',
      size: size,
      game: game,
    );
    images[design.frontPath] = front;
    if (back != null) images[design.backPath!] = back;
    designs.add(design);
    return design;
  }

  @override
  Future<Design> replaceWithPng(
    Design design, {
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  }) async {
    if (error != null) throw error!;
    final id = 'd${++_next + designs.length}';
    final replaced = Design(
      id: id,
      name: design.name,
      identity: identity,
      cardName: cardName,
      createdAt: design.createdAt,
      frontPath: '/designs/$id-front.png',
      backPath: back == null ? null : '/designs/$id-back.png',
      size: size,
      game: game,
    );
    images[replaced.frontPath] = front;
    if (back != null) images[replaced.backPath!] = back;
    final at = designs.indexWhere((d) => d.id == design.id);
    designs[at] = replaced;
    return replaced;
  }
}

/// Localisations scriptées (FT-079) : `set/num/lang` → JSON, absent = 404.
class FakeLocalized implements LocalizedCardGateway {
  FakeLocalized([Map<String, Map<String, Object?>>? cards])
    : cards = cards ?? {};

  final Map<String, Map<String, Object?>> cards;
  final List<String> requests = [];

  /// Requêtes retenues jusqu'à `complete()` (ordre des réponses maîtrisé).
  final Map<String, Completer<void>> holds = {};

  /// Requêtes qui échouent une fois (réseau coupé), puis répondent.
  final Set<String> failOnce = {};

  @override
  Future<Map<String, Object?>?> localized(
    String set,
    String number,
    String lang,
  ) async {
    final key = '$set/$number/$lang';
    requests.add(key);
    await holds[key]?.future;
    if (failOnce.remove(key)) throw StateError('offline: $key');
    return cards[key];
  }
}

/// FT-082 : images Gatherer scriptées par `set/numéro/langue` (rien par
/// défaut). [requests] note `… (2 faces)` pour une double face.
class FakeScanSource implements ScanSource {
  final Map<String, Scan> scans = {};
  final List<String> requests = [];

  /// Impressions × langues dont la recherche échoue (réseau).
  final Set<String> fail = {};

  /// Réponses retenues jusqu'à `complete()`.
  Completer<void>? gate;

  @override
  Future<Scan?> scan({
    required String set,
    required String number,
    required CardLanguage language,
    required String name,
    String? printedName,
    bool twoSided = false,
  }) async {
    final key = '$set/$number/${language.code}';
    requests.add(twoSided ? '$key (2 faces)' : key);
    await gate?.future;
    if (fail.contains(key)) throw StateError('offline: $key');
    return scans[key];
  }
}
