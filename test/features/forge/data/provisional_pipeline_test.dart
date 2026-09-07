import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

import 'package:proxyforge/features/forge/data/provisional/provisional_pipeline.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/models/zip_entry.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/card_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';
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

/// Cache factice : hit à partir du deuxième appel, ou erreur.
class FakeCache implements ImageCache {
  FakeCache({this.error});

  final Object? error;
  int calls = 0;

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    calls++;
    if (error != null) throw error!;
    return CachedImage(path: '/cache/${key.value}.png', fromCache: calls == 2);
  }
}

/// Écrivain ZIP factice : enregistre le plan, rend un résultat ou lève.
class FakeZipWriter implements ZipWriter {
  FakeZipWriter({this.error});

  final Object? error;
  String? zipPath;
  List<ZipEntry>? entries;

  @override
  Future<ZipResult> write({
    required String zipPath,
    required List<ZipEntry> entries,
  }) async {
    this.zipPath = zipPath;
    this.entries = entries;
    if (error != null) throw error!;
    return ZipResult(path: zipPath, fileCount: entries.length, bytes: 1234);
  }
}

final boltFace = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://c/bolt.png'),
);
final delverFront = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://c/d1.png'),
);
final delverBack = CardFace(
  side: FaceSide.back,
  imageUrl: Uri.parse('https://c/d2.png'),
);

ResolveResult twoCards() => ResolveResult(
  resolved: {
    const CardKey('2ed-162'): ResolvedCard(
      key: const CardKey('2ed-162'),
      name: 'Lightning Bolt',
      faces: [boltFace],
    ),
    const CardKey('isd-51'): ResolvedCard(
      key: const CardKey('isd-51'),
      name: 'Delver of Secrets // Insectile Aberration',
      faces: [delverFront, delverBack],
    ),
  },
  notFound: const [],
);

const request = ForgeRequest(
  text: '1 Kambal (OTJ) 211\n4 Lightning Bolt (2ED) 162\nSideboard',
  settings: ForgeSettings(outputDir: '/out'),
  zipBaseName: 'decklist',
);

const notFound = NotFoundCard(name: 'Kambal', setCode: 'otj', number: '211');

void main() {
  test(
    'AC-9 - Parse then resolve then an empty zip when nothing resolved',
    () async {
      final pipeline = ProvisionalPipeline(
        resolver: FakeResolver(
          result: const ResolveResult(resolved: {}, notFound: [notFound]),
        ),
        cache: FakeCache(),
        zipWriter: FakeZipWriter(),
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
      expect(
        events[3],
        const UpscaleSkipped(reason: UpscaleSkipReason.unavailable),
      );
      expect(events[4], const ZipStarted());
      expect(
        events[5],
        isA<ZipCompleted>().having((e) => e.fileCount, 'files', 0),
      );
      expect(events, hasLength(6));
    },
  );

  test('AC-9 - Scryfall error becomes ScryfallUnreachable', () async {
    final pipeline = ProvisionalPipeline(
      resolver: FakeResolver(
        error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
      ),
      cache: FakeCache(),
      zipWriter: FakeZipWriter(),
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
    final pipeline = ProvisionalPipeline(
      resolver: FakeResolver(
        error: const ScryfallRejected(status: 400, details: 'bad'),
      ),
      cache: FakeCache(),
      zipWriter: FakeZipWriter(),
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
    final pipeline = ProvisionalPipeline(
      resolver: FakeResolver(),
      cache: FakeCache(),
      zipWriter: FakeZipWriter(),
    );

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

  group('FT-004 — étape 3', () {
    test('AC-7 - Download progress per face then honest failure', () async {
      final cache = FakeCache();
      final pipeline = ProvisionalPipeline(
        resolver: FakeResolver(result: twoCards()),
        cache: cache,
        zipWriter: FakeZipWriter(),
      );

      final events = await pipeline.run(request).toList();

      final i = events.indexWhere((e) => e is ResolveCompleted);
      expect(events.sublist(i + 1), const [
        DownloadProgress(done: 1, total: 3, cacheHits: 0),
        DownloadProgress(done: 2, total: 3, cacheHits: 1),
        DownloadProgress(done: 3, total: 3, cacheHits: 1),
        UpscaleSkipped(reason: UpscaleSkipReason.unavailable),
        ZipStarted(),
        // 4 exemplaires de Bolt ; Delver est résolu mais absent de la decklist.
        ZipCompleted(path: '/out/decklist.zip', fileCount: 4, bytes: 1234),
      ]);
      expect(cache.calls, 3);
    });

    test('AC-7 - Download error', () async {
      final pipeline = ProvisionalPipeline(
        resolver: FakeResolver(result: twoCards()),
        cache: FakeCache(
          error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 60),
        ),
        zipWriter: FakeZipWriter(),
      );

      final events = await pipeline.run(request).toList();

      expect(
        events.last,
        const Failed(
          failure: ScryfallUnreachable(attempts: 3, timeoutSeconds: 60),
        ),
      );
    });
  });

  group('FT-006 — étape 5', () {
    test(
      'AC-7 - Five steps end with a real plan handed to the writer',
      () async {
        final writer = FakeZipWriter();
        final bolt = ResolvedCard(
          key: const CardKey('2ed-162'),
          name: 'Lightning Bolt',
          faces: [boltFace],
        );
        final pipeline = ProvisionalPipeline(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {bolt.key: bolt},
              notFound: const [],
            ),
          ),
          cache: FakeCache(),
          zipWriter: writer,
        );

        final events = await pipeline
            .run(
              const ForgeRequest(
                text: '4 Lightning Bolt (2ED) 162',
                settings: ForgeSettings(outputDir: '/out'),
                zipBaseName: 'deck-test',
              ),
            )
            .toList();

        expect(events.map((e) => e.runtimeType), [
          ParseCompleted,
          ResolveProgress,
          ResolveCompleted,
          DownloadProgress,
          UpscaleSkipped,
          ZipStarted,
          ZipCompleted,
        ]);
        expect(writer.zipPath, '/out/deck-test.zip');
        expect(writer.entries!.map((z) => z.arcname), [
          for (var i = 1; i <= 4; i++) 'Lightning Bolt [$i].png',
        ]);
        expect(writer.entries!.first.sourcePath, '/cache/2ed-162.png');
        expect(
          events.last,
          const ZipCompleted(
            path: '/out/deck-test.zip',
            fileCount: 4,
            bytes: 1234,
          ),
        );
      },
    );

    test('AC-7 - Write failure', () async {
      final pipeline = ProvisionalPipeline(
        resolver: FakeResolver(result: twoCards()),
        cache: FakeCache(),
        zipWriter: FakeZipWriter(
          error: const FileSystemException('Disk full', '/out/decklist.zip'),
        ),
      );

      final events = await pipeline.run(request).toList();

      expect(
        events.last,
        isA<Failed>().having(
          (e) => e.failure,
          'failure',
          isA<OutputWriteFailed>()
              .having((f) => f.path, 'path', '/out/decklist.zip')
              .having((f) => f.reason, 'reason', contains('Disk full')),
        ),
      );
    });
  });
}
