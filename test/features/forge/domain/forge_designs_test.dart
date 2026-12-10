import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/design_binding.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';
import 'forge_orchestrator_illustration_test.dart' show FakeBlender, box2015;
import '../../../support/game_fakes.dart';

final bolt = ResolvedCard(
  key: const CardKey('2x2-117'),
  name: 'Lightning Bolt',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/bolt.png')),
  ],
  identity: 'OB',
  set: '2x2',
  number: '117',
  illustration: box2015,
);

final delver = ResolvedCard(
  key: const CardKey('isd-51'),
  name: 'Delver of Secrets',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/d.png')),
    CardFace(side: FaceSide.back, imageUrl: Uri.parse('https://c/d-b.png')),
  ],
  identity: 'OD',
  set: 'isd',
  number: '51',
);

final alter = Design(
  id: 'a1',
  name: 'Bolt alter',
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '/designs/a1-front.png',
  size: const ImageSize(644, 900),
);

final delverAlter = Design(
  id: 'a2',
  name: 'Delver alter',
  identity: 'OD',
  cardName: 'Delver of Secrets',
  createdAt: DateTime.utc(2026, 11, 2),
  frontPath: '/designs/a2-front.png',
  size: const ImageSize(1488, 2079),
);

/// Enregistre les faces demandées au cache Scryfall.
class RecordingCache implements ImageCache {
  final List<(CardKey, FaceSide)> fetched = [];

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    fetched.add((key, face.side));
    final suffix = face.side == FaceSide.back ? '-back' : '';
    return CachedImage(
      path: '/cache/${key.value}$suffix.png',
      fromCache: false,
    );
  }
}

void main() {
  group('FT-077 AC-4 bindDesigns', () {
    List<DeckEntry> parse(String text) =>
        const DecklistParser().parse(text).entries;

    test('a perso line is rekeyed and gets the design faces', () {
      final b = bindDesigns(
        parse(
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n1 Shock (M21) 159',
        ),
        {bolt.key: bolt},
        DesignLibrary([alter]),
      );
      expect(b.entries.first.key, const CardKey('perso-a1'));
      expect(b.entries.first.printKey, bolt.key);
      expect(b.entries.last.key, const CardKey('m21-159'));
      final card = b.resolved[const CardKey('perso-a1')]!;
      expect(card.name, 'Lightning Bolt');
      expect(card.faces.single.imageUrl, Uri.file('/designs/a1-front.png'));
      expect(card.illustration, isNull);
      expect(card.identity, 'OB');
      // L'impression Scryfall reste résolue pour les autres lignes.
      expect(b.resolved[bolt.key], bolt);
      expect(b.missing, isEmpty);
    });

    test('a DFC without a perso back keeps the Scryfall back face', () {
      final b = bindDesigns(
        parse('4 Delver of Secrets (ISD) 51 [perso: Delver alter]'),
        {delver.key: delver},
        DesignLibrary([delverAlter]),
      );
      final faces = b.resolved[const CardKey('perso-a2')]!.faces;
      expect(faces.map((f) => f.side), [FaceSide.front, FaceSide.back]);
      expect(faces.first.imageUrl, Uri.file('/designs/a2-front.png'));
      expect(faces.last.imageUrl, Uri.parse('https://c/d-b.png'));
    });

    test('a perso back replaces the Scryfall back', () {
      final both = delverAlter.withImages(
        id: 'a2',
        frontPath: '/designs/a2-front.png',
        backPath: '/designs/a2-back.png',
        size: delverAlter.size,
      );
      final b = bindDesigns(
        parse('4 Delver of Secrets (ISD) 51 [perso: Delver alter]'),
        {delver.key: delver},
        DesignLibrary([both]),
      );
      expect(
        b.resolved[const CardKey('perso-a2')]!.faces.last.imageUrl,
        Uri.file('/designs/a2-back.png'),
      );
    });

    test('an unknown name or another card is a missing image', () {
      for (final library in [
        const DesignLibrary([]),
        DesignLibrary([delverAlter.renamed('Bolt alter')]),
      ]) {
        final b = bindDesigns(
          parse('4 Lightning Bolt (2X2) 117 [perso: Bolt alter]'),
          {bolt.key: bolt},
          library,
        );
        expect(b.entries.single.key, bolt.key);
        expect(b.resolved.keys, [bolt.key]);
        expect(b.missing, const [
          MissingDesign(
            name: 'Bolt alter',
            cardName: 'Lightning Bolt',
            code: '2X2 117',
          ),
        ]);
      }
    });

    test('a perso line whose card is not found stays not found', () {
      final b = bindDesigns(
        parse('4 Lightning Bolt (2X2) 117 [perso: Bolt alter]'),
        const {},
        DesignLibrary([alter]),
      );
      expect(b.entries.single.designId, isNull);
      expect(b.resolved, isEmpty);
      expect(b.missing, isEmpty);
    });
  });

  group('FT-077 AC-4 forge with a custom design', () {
    Future<
      (
        List<ForgeEvent>,
        RecordingCache,
        FakeWorkspace,
        FakeBlender,
        FakePdfWriter,
        FakeTextWriter,
      )
    >
    forge(
      String text, {
      List<ResolvedCard>? cards,
      List<Design>? designs,
      Set<String> upscaled = const {},
    }) async {
      final all = cards ?? [bolt];
      final cache = RecordingCache();
      final workspace = FakeWorkspace(existing: upscaled);
      final blender = FakeBlender();
      final pdf = FakePdfWriter();
      final texts = FakeTextWriter();
      final o = ForgeOrchestrator(
        game: testGame(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {for (final c in all) c.key: c},
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(),
        ),
        cache: cache,
        workspaces: FakeWorkspaceFactory(workspace),
        runner: FakeRunner(),
        pdfWriter: pdf,
        upscaleCache: FakeUpscaleCache(),
        textWriter: texts,
        blender: blender,
        designs: FakeDesignStore(designs: designs ?? [alter]),
      );
      final events = await o
          .run(
            ForgeRequest(
              text: text,
              settings: const ForgeSettings(
                outputDir: '/out',
                model: 'realesrgan-x4plus',
                illustrationUpscale: 30,
              ),
              baseName: 'deck',
              engine: readyEngine,
            ),
          )
          .toList();
      return (events, cache, workspace, blender, pdf, texts);
    }

    test(
      'the design is printed instead of Scryfall, upscaled, never blended',
      () async {
        final (events, cache, workspace, blender, pdf, texts) = await forge(
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]',
          upscaled: {'/work/upscaled/perso-a1.png'},
        );
        expect(events.last, isA<PdfCompleted>());
        expect(cache.fetched, isEmpty);
        expect(workspace.copies, [('/designs/a1-front.png', 'perso-a1.png')]);
        expect(blender.calls, isEmpty);
        expect(
          pdf.images,
          List.filled(4, '/ucache/realesrgan-x4plus-x2/perso-a1.png'),
        );
        expect(
          texts.writes.single.$2,
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n',
        );
      },
    );

    test('a mixed split prints two distinct images', () async {
      final (_, cache, _, blender, pdf, texts) = await forge(
        '2 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n2 Lightning Bolt (2X2) 117',
        upscaled: {'/work/upscaled/perso-a1.png', '/work/upscaled/2x2-117.png'},
      );
      expect(cache.fetched, [(bolt.key, FaceSide.front)]);
      expect(blender.calls.map((c) => c.$1), [bolt.key]);
      final images = pdf.images;
      expect(images, hasLength(4));
      expect(images.toSet(), hasLength(2));
      expect(images.where((path) => path.contains('perso-a1')), hasLength(2));
      expect(
        texts.writes.single.$2,
        '2 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n2 Lightning Bolt (2X2) 117\n',
      );
    });

    test('a DFC design downloads only the Scryfall back', () async {
      final (_, cache, workspace, _, _, _) = await forge(
        '4 Delver of Secrets (ISD) 51 [perso: Delver alter]',
        cards: [delver],
        designs: [delverAlter],
        upscaled: {
          '/work/upscaled/perso-a2.png',
          '/work/upscaled/perso-a2-back.png',
        },
      );
      expect(cache.fetched, [(const CardKey('perso-a2'), FaceSide.back)]);
      expect(workspace.copies.first, ('/designs/a2-front.png', 'perso-a2.png'));
    });

    test('a missing design falls back to Scryfall and is reported', () async {
      final (events, cache, _, _, pdf, _) = await forge(
        '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]',
        designs: const [],
        upscaled: {'/work/upscaled/2x2-117.png'},
      );
      expect(cache.fetched, [(bolt.key, FaceSide.front)]);
      expect(events.whereType<ResolveCompleted>().single.missingDesigns, const [
        MissingDesign(
          name: 'Bolt alter',
          cardName: 'Lightning Bolt',
          code: '2X2 117',
        ),
      ]);
      expect(pdf.images, hasLength(4));
      expect(pdf.images.where((path) => path.contains('perso')), isEmpty);
    });
  });
}
