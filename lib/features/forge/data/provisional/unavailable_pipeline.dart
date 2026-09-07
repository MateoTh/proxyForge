import '../../domain/decklist_parser.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/ports/forge_pipeline.dart';

/// Provisoire (FT-002, registre des dettes) : parse réel (FT-001), puis
/// échec explicite — cette version ne sait pas encore résoudre, télécharger
/// ni zipper. Remplacé par l'orchestrateur réel à FT-007.
class UnavailablePipeline implements ForgePipeline {
  const UnavailablePipeline({this.parser = const DecklistParser()});

  final DecklistParser parser;

  @override
  Stream<ForgeEvent> run(ForgeRequest request) async* {
    final result = parser.parse(request.text);
    if (result.entries.isEmpty) {
      yield Failed(
        failure: NoCardRecognized(
          lineCount: result.entries.length + result.unrecognized.length,
        ),
      );
      return;
    }
    yield ParseCompleted(
      lineCount: result.entries.length,
      cardCount: result.entries.fold(0, (sum, e) => sum + e.qty),
      unrecognized: result.unrecognized,
    );
    yield const Failed(failure: PipelineUnavailable());
  }
}
