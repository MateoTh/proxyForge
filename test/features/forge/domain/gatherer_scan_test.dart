import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/scan_source.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';
import 'language_binding_test.dart' show card, parse, scryfall;

final kambal = card('otj-211', 'Kambal, Profiteering Mayor');
final gathererUrl = Uri.parse(
  'https://gatherer-static.wizards.com/Cards/medium/ABC.webp',
);
final gathererBack = Uri.parse(
  'https://gatherer-static.wizards.com/Cards/medium/DEF.webp',
);

class FakeScans implements ScanSource {
  FakeScans({this.url, this.back, this.error});

  final Uri? url;
  final Uri? back;
  final Object? error;
  final List<String> requests = [];

  @override
  Future<Scan?> scan({
    required String set,
    required String number,
    required CardLanguage language,
    required String name,
    String? printedName,
    bool twoSided = false,
  }) async {
    requests.add(
      '$set/$number/${language.code}/$name/$printedName'
      '${twoSided ? ' (2 faces)' : ''}',
    );
    if (error != null) throw error!;
    final front = url;
    return front == null ? null : Scan(front: front, back: back);
  }
}

Map<String, Object?> kambalFr({String status = 'lowres', bool dfc = false}) => {
  ...scryfall('otj', '211', 'fr'),
  'image_status': status,
  if (dfc) ...{
    'layout': 'transform',
    'image_uris': null,
    'card_faces': [
      {
        'image_uris': {'png': 'https://c/png/front.png'},
      },
      {
        'image_uris': {'png': 'https://c/png/back.png'},
      },
    ],
  },
};

Future<ResolvedCard> localize(
  Map<String, Object?> json,
  ScanSource? scans,
) async {
  final b =
      await LanguageLocalizer(
        gateway: FakeLocalized({'otj/211/fr': json}),
        faces: const FaceExtractor(),
        scans: scans,
      ).localize(parse('1 Kambal, Profiteering Mayor (OTJ) 211'), {
        kambal.key: kambal,
      }, preferred: CardLanguage.fr);
  return b.resolved[const CardKey('otj-211~fr')]!;
}

void main() {
  group('FT-082 AC-1 a low-res localized print takes the Gatherer image', () {
    test('front face from Gatherer, no longer low-res', () async {
      final scans = FakeScans(url: gathererUrl);
      final fr = await localize(kambalFr(), scans);

      expect(scans.requests, [
        'otj/211/fr/Kambal, Profiteering Mayor/Kambal, maire profiteur',
      ]);
      expect(fr.faces, [
        CardFace(
          side: FaceSide.front,
          imageUrl: gathererUrl,
          source: CardFace.gatherer,
        ),
      ]);
      expect(fr.lowRes, isFalse);
      expect(fr.lang, 'fr');
      expect(fr.printedName, 'Kambal, maire profiteur');
    });
  });

  test('FT-082 AC-1 a high-res Scryfall scan takes Gatherer too '
      '(user decision of 2026-12-01)', () async {
    final scans = FakeScans(url: gathererUrl);
    final fr = await localize(kambalFr(status: 'highres_scan'), scans);
    expect(scans.requests, hasLength(1));
    expect(fr.faces.single.source, CardFace.gatherer);
    expect(fr.faces.single.imageUrl, gathererUrl);
  });

  group('FT-082 AC-7 two-faced cards', () {
    test('front and back from Gatherer', () async {
      final scans = FakeScans(url: gathererUrl, back: gathererBack);
      final fr = await localize(kambalFr(dfc: true), scans);
      expect(scans.requests, [
        'otj/211/fr/Kambal, Profiteering Mayor/Kambal, maire profiteur'
            ' (2 faces)',
      ]);
      expect(fr.faces, [
        CardFace(
          side: FaceSide.front,
          imageUrl: gathererUrl,
          source: CardFace.gatherer,
        ),
        CardFace(
          side: FaceSide.back,
          imageUrl: gathererBack,
          source: CardFace.gatherer,
        ),
      ]);
      expect(fr.lowRes, isFalse);
    });

    test('no usable back: both faces stay on Scryfall', () async {
      final fr = await localize(
        kambalFr(dfc: true),
        FakeScans(url: gathererUrl),
      );
      expect(fr.faces.map((f) => (f.imageUrl.toString(), f.source)), [
        ('https://c/png/front.png', null),
        ('https://c/png/back.png', null),
      ]);
    });

    test('no Gatherer page: both faces stay on Scryfall', () async {
      final fr = await localize(kambalFr(dfc: true), FakeScans());
      expect(fr.faces.every((f) => f.source == null), isTrue);
    });

    test('a one-image card ignores a back sent anyway', () async {
      final scans = FakeScans(url: gathererUrl, back: gathererBack);
      final fr = await localize(kambalFr(), scans);
      expect(scans.requests.single, isNot(endsWith('(2 faces)')));
      expect(fr.faces.single.imageUrl, gathererUrl);
    });
  });

  group('FT-082 AC-2 Scryfall kept', () {
    test('no Gatherer page', () async {
      final fr = await localize(kambalFr(), FakeScans());
      expect(fr.faces.single.source, isNull);
      expect(fr.lowRes, isTrue);
    });

    test('no source wired (mobile, tests): unchanged', () async {
      final fr = await localize(kambalFr(), null);
      expect(fr.faces.single.source, isNull);
    });
  });

  test('FT-082 AC-3 a Gatherer error keeps Scryfall', () async {
    final fr = await localize(
      kambalFr(),
      FakeScans(error: StateError('offline')),
    );
    expect(fr.faces.single.source, isNull);
    expect(fr.lowRes, isTrue);
  });

  test('FT-082 AC-4 the Gatherer image has its own cache keys', () async {
    final zip = FakeZipWriter();
    final cache = FakeUpscaleCache();
    final o = ForgeOrchestrator(
      resolver: FakeResolver(
        result: ResolveResult(
          resolved: {kambal.key: kambal},
          notFound: const [],
        ),
      ),
      cache: FakeCache(),
      workspaces: FakeWorkspaceFactory(
        FakeWorkspace(existing: {'/work/upscaled/otj-211~fr@gatherer.png'}),
      ),
      runner: FakeRunner(),
      zipWriter: zip,
      pdfWriter: FakePdfWriter(),
      upscaleCache: cache,
      textWriter: FakeTextWriter(),
      tokenResolver: FakeTokenResolver(),
      localizer: LanguageLocalizer(
        gateway: FakeLocalized({'otj/211/fr': kambalFr()}),
        faces: const FaceExtractor(),
        scans: FakeScans(url: gathererUrl),
      ),
    );
    final events = await o
        .run(
          ForgeRequest(
            text: '1 Kambal, Profiteering Mayor (OTJ) 211',
            settings: const ForgeSettings(
              outputDir: '/out',
              output: OutputKind.zip,
              model: 'upscayl-standard-4x',
              preferredLanguage: CardLanguage.fr,
            ),
            zipBaseName: 'deck',
            engine: readyEngine,
          ),
        )
        .toList();

    expect(events.last, isA<ZipCompleted>());
    expect(cache.lookups, [
      FakeUpscaleCache.id(
        const CardKey('otj-211~fr@gatherer'),
        FaceSide.front,
        'upscayl-standard-4x',
        Scale.x2,
      ),
    ]);
    expect(cache.stores.single.$1, cache.lookups.single);
  });
}
