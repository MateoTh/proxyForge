import '../../domain/decklist_parser.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/models/scryfall_error.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/image_cache.dart';
import '../../domain/ports/forge_pipeline.dart';

/// Provisoire (FT-002, registre des dettes) : parsing (FT-001), résolution
/// Scryfall (FT-003) et téléchargement en cache (FT-004) réels, puis échec
/// explicite — cette version ne sait pas encore upscaler ni zipper. Remplacé
/// par l'orchestrateur réel à FT-007.
class UnavailablePipeline implements ForgePipeline {
  const UnavailablePipeline({
    required this.resolver,
    required this.cache,
    this.parser = const DecklistParser(),
  });

  final CardResolver resolver;
  final ImageCache cache;
  final DecklistParser parser;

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
    var done = 0;
    var hits = 0;
    for (final (key, face) in faces) {
      try {
        final image = await cache.fetch(key, face);
        if (image.fromCache) hits++;
      } on ScryfallError catch (e) {
        yield Failed(failure: _mapError(e));
        return;
      }
      done++;
      yield DownloadProgress(done: done, total: faces.length, cacheHits: hits);
    }

    yield const Failed(failure: PipelineUnavailable());
  }

  /// `ScryfallRejected` (4xx = corps malformé = bug) partage la carte
  /// « Scryfall injoignable » : dette FT-003, pas de copy dédiée.
  static ForgeFailure _mapError(ScryfallError e) => switch (e) {
    ScryfallNetworkError(:final attempts, :final timeoutSeconds) =>
      ScryfallUnreachable(attempts: attempts, timeoutSeconds: timeoutSeconds),
    ScryfallRejected() => ScryfallUnreachable(attempts: 1, timeoutSeconds: 30),
  };
}
