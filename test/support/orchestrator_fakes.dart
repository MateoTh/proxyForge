import 'dart:async';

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
import 'package:proxyforge/features/forge/domain/models/zip_entry.dart';
import 'package:proxyforge/features/forge/domain/ports/card_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';
import 'package:proxyforge/features/forge/domain/ports/pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/ports/text_writer.dart';
import 'package:proxyforge/features/forge/domain/ports/token_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/upscale_cache.dart';
import 'package:proxyforge/features/forge/domain/ports/upscale_runner.dart';
import 'package:proxyforge/features/forge/domain/ports/workspace.dart';
import 'package:proxyforge/features/forge/domain/ports/zip_writer.dart';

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

class FakeZipWriter implements ZipWriter {
  FakeZipWriter({this.error});

  final Object? error;
  String? zipPath;
  List<ZipEntry>? entries;
  int writes = 0;

  @override
  Future<ZipResult> write({
    required String zipPath,
    required List<ZipEntry> entries,
  }) async {
    writes++;
    this.zipPath = zipPath;
    this.entries = entries;
    if (error != null) throw error!;
    return ZipResult(path: zipPath, fileCount: entries.length, bytes: 1234);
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
    Set<String> excludeOracleIds = const {},
  }) async {
    received.add(List.of(parts));
    excluded.add(Set.of(excludeOracleIds));
    if (error != null) throw error!;
    return tokens;
  }
}
