import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/provisional/unavailable_pipeline.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/card_resolver.dart';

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

const request = ForgeRequest(
  text: '1 Kambal (OTJ) 211\n4 Lightning Bolt (2ED) 162\nSideboard',
  settings: ForgeSettings(outputDir: '/out'),
  zipBaseName: 'decklist',
);

const notFound = NotFoundCard(name: 'Kambal', setCode: 'otj', number: '211');

void main() {
  test('AC-9 - Parse then resolve then honest failure', () async {
    final pipeline = UnavailablePipeline(
      resolver: FakeResolver(
        result: const ResolveResult(resolved: {}, notFound: [notFound]),
      ),
    );

    final events = await pipeline.run(request).toList();

    expect(
      events[0],
      isA<ParseCompleted>()
          .having((e) => e.lineCount, 'lines', 2)
          .having((e) => e.cardCount, 'cards', 5)
          .having(
            (e) => e.unrecognized.single.raw,
            'unrecognized',
            'Sideboard',
          ),
    );
    expect(
      events[1],
      const ResolveProgress(uniqueCount: 2, batchIndex: 1, batchCount: 1),
    );
    expect(events[2], const ResolveCompleted(notFound: [notFound]));
    expect(events[3], const Failed(failure: PipelineUnavailable()));
    expect(events, hasLength(4));
  });

  test('AC-9 - Scryfall error becomes ScryfallUnreachable', () async {
    final pipeline = UnavailablePipeline(
      resolver: FakeResolver(
        error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
      ),
    );

    final events = await pipeline.run(request).toList();

    expect(
      events.last,
      const Failed(
        failure: ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
      ),
    );
    expect(events.whereType<ResolveCompleted>(), isEmpty);
  });

  test('AC-9 - Rejected request is reported with the same failure', () async {
    final pipeline = UnavailablePipeline(
      resolver: FakeResolver(
        error: const ScryfallRejected(status: 400, details: 'bad'),
      ),
    );

    final events = await pipeline.run(request).toList();

    expect(
      events.last,
      isA<Failed>().having(
        (e) => e.failure,
        'failure',
        isA<ScryfallUnreachable>(),
      ),
    );
  });

  test('AC-9 - No recognized card fails before any resolution', () async {
    final pipeline = UnavailablePipeline(resolver: FakeResolver());

    final events = await pipeline
        .run(
          const ForgeRequest(
            text: 'Deck\nSideboard',
            settings: ForgeSettings(outputDir: '/out'),
            zipBaseName: 'decklist',
          ),
        )
        .toList();

    expect(events, const [Failed(failure: NoCardRecognized(lineCount: 2))]);
  });
}
