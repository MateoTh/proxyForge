import '../../domain/decklist_parser.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/scryfall_error.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/forge_pipeline.dart';

/// Provisoire (FT-002, registre des dettes) : parsing réel (FT-001) et
/// résolution Scryfall réelle (FT-003), puis échec explicite — cette version
/// ne sait pas encore télécharger ni zipper. Remplacé par l'orchestrateur
/// réel à FT-007.
class UnavailablePipeline implements ForgePipeline {
  const UnavailablePipeline({
    required this.resolver,
    this.parser = const DecklistParser(),
  });

  final CardResolver resolver;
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
    try {
      final result = await resolver.resolve(
        parsed.entries,
        onProgress: (u, i, n) => progress.add(
          ResolveProgress(uniqueCount: u, batchIndex: i, batchCount: n),
        ),
      );
      yield* Stream.fromIterable(progress);
      yield ResolveCompleted(notFound: result.notFound);
    } on ScryfallError catch (e) {
      yield* Stream.fromIterable(progress);
      yield Failed(failure: _mapError(e));
      return;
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
