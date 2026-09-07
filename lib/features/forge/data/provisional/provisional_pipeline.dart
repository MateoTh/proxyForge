import 'dart:io';

import '../../domain/decklist_parser.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/models/zip_entry.dart';
import '../../domain/models/scryfall_error.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/ports/image_cache.dart';
import '../../domain/ports/zip_writer.dart';
import '../../domain/zip_planner.dart';
import '../../domain/ports/forge_pipeline.dart';

/// Provisoire (FT-002, registre des dettes) : les cinq étapes sont réelles
/// **sauf l'upscale** (FT-001 parsing, FT-003 résolution, FT-004 cache,
/// FT-006 ZIP) — l'étape 4 est signalée `UpscaleSkipped(unavailable)`.
/// Remplacé par l'orchestrateur définitif à FT-007.
class ProvisionalPipeline implements ForgePipeline {
  const ProvisionalPipeline({
    required this.resolver,
    required this.cache,
    required this.zipWriter,
    this.parser = const DecklistParser(),
    this.planner = const ZipPlanner(),
  });

  final CardResolver resolver;
  final ImageCache cache;
  final ZipWriter zipWriter;
  final DecklistParser parser;
  final ZipPlanner planner;

  @override
  Stream<ForgeEvent> run(ForgeRequest request) async* {
    final parsed = parser.parse(request.text);
    if (parsed.entries.isEmpty) {
      yield Failed(
        failure: NoCardRecognized(
          lineCount: parsed.entries.length + parsed.unrecognized.length,
        ),
      );
      return;
    }
    yield ParseCompleted(
      lineCount: parsed.entries.length,
      cardCount: parsed.entries.fold(0, (sum, e) => sum + e.qty),
      unrecognized: parsed.unrecognized,
    );

    // Le résolveur rapporte sa progression par callback ; un `async*` ne
    // peut pas `yield` depuis un callback, on relaie donc les lots après coup.
    final progress = <ResolveProgress>[];
    final ResolveResult result;
    try {
      result = await resolver.resolve(
        parsed.entries,
        onProgress: (u, i, n) => progress.add(
          ResolveProgress(uniqueCount: u, batchIndex: i, batchCount: n),
        ),
      );
    } on ScryfallError catch (e) {
      yield* Stream.fromIterable(progress);
      yield Failed(failure: _mapError(e));
      return;
    }
    yield* Stream.fromIterable(progress);
    yield ResolveCompleted(notFound: result.notFound);

    // Étape 3 : une image par face de carte unique, cache d'abord.
    final faces = [
      for (final card in result.resolved.values)
        for (final face in card.faces) (card.key, face),
    ];
    final images = <(CardKey, FaceSide), String>{};
    var done = 0;
    var hits = 0;
    for (final (key, face) in faces) {
      try {
        final image = await cache.fetch(key, face);
        if (image.fromCache) hits++;
        images[(key, face.side)] = image.path;
      } on ScryfallError catch (e) {
        yield Failed(failure: _mapError(e));
        return;
      }
      done++;
      yield DownloadProgress(done: done, total: faces.length, cacheHits: hits);
    }

    // Étape 4 : pas encore d'upscale — dit tel quel.
    yield const UpscaleSkipped(reason: UpscaleSkipReason.unavailable);

    // Étape 5.
    yield const ZipStarted();
    final zipPath = _join(
      request.settings.outputDir,
      '${request.zipBaseName}.zip',
    );
    final plan = planner.plan(
      entries: parsed.entries,
      resolved: result.resolved,
      images: images,
      backSuffix: request.settings.backSuffix,
    );
    final ZipResult zip;
    try {
      zip = await zipWriter.write(zipPath: zipPath, entries: plan);
    } on FileSystemException catch (e) {
      yield Failed(
        failure: OutputWriteFailed(
          path: e.path ?? zipPath,
          reason: e.osError?.message.isNotEmpty == true
              ? '${e.message} (${e.osError!.message})'
              : e.message,
        ),
      );
      return;
    }
    yield ZipCompleted(
      path: zip.path,
      fileCount: zip.fileCount,
      bytes: zip.bytes,
    );
  }

  /// `ScryfallRejected` (4xx = corps malformé = bug) partage la carte
  /// « Scryfall injoignable » : dette FT-003, pas de copy dédiée.
  static ForgeFailure _mapError(ScryfallError e) => switch (e) {
    ScryfallNetworkError(:final attempts, :final timeoutSeconds) =>
      ScryfallUnreachable(attempts: attempts, timeoutSeconds: timeoutSeconds),
    ScryfallRejected() => ScryfallUnreachable(attempts: 1, timeoutSeconds: 30),
  };

  static String _join(String dir, String file) {
    final sep = Platform.pathSeparator;
    return dir.endsWith(sep) ? '$dir$file' : '$dir$sep$file';
  }
}
