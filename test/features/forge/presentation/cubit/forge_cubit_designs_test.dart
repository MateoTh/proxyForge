import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

import '../../../../support/forge_fakes.dart';

const boltKey = CardKey('2x2-117');
const solKey = CardKey('c21-263');
const deck = '4 Lightning Bolt (2X2) 117\n1 Sol Ring (C21) 263';
const landscape = '/u/bolt-alter.png';

ResolvedCard card(String key, String name, String oracle, {bool dfc = false}) =>
    ResolvedCard(
      key: CardKey(key),
      name: name,
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/$key.png'),
        ),
        if (dfc)
          CardFace(
            side: FaceSide.back,
            imageUrl: Uri.parse('https://c/$key-b.png'),
          ),
      ],
      oracleId: oracle,
      thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
      set: key.split('-').first,
      number: key.split('-').last,
    );

final bolt = card('2x2-117', 'Lightning Bolt', 'OB');
final sol = card('c21-263', 'Sol Ring', 'OS');
final delver = card('isd-51', 'Delver of Secrets', 'OD', dfc: true);

Design design(String id, String name, {String oracle = 'OB', int day = 1}) =>
    Design(
      id: id,
      name: name,
      oracleId: oracle,
      cardName: 'Lightning Bolt',
      createdAt: DateTime.utc(2026, 11, day),
      frontPath: '/designs/$id-front.png',
      size: const ImageSize(644, 900),
    );

final alter = design('a1', 'Bolt alter', day: 1);
final foil = design('a2', 'Bolt foil-look', day: 2);

Printing printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  Future<ForgeCubit> opened(
    ForgeCubit c, {
    String text = deck,
    List<ResolvedCard>? cards,
    List<Design> library = const [],
  }) async {
    h.designs.designs.addAll(library);
    h.designs.sizes[landscape] = const ImageSize(1200, 900);
    h.designs.sizes['/u/delver-back.png'] = const ImageSize(1488, 2079);
    await c.start();
    c.pasteText(text);
    final all = cards ?? [bolt, sol];
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {for (final x in all) x.key: x},
            notFound: const [],
          ),
        );
    when(
      () => h.printings.printings('OB', multilingual: false),
    ).thenAnswer((_) async => [printing('2x2', '117'), printing('m11', '149')]);
    await c.openPreview();
    return c;
  }

  List<(String, int, String?)> groups(
    ForgeCubit c, [
    String name = 'Lightning Bolt',
  ]) => [
    for (final x in c.state.preview!.cards)
      if (x.name == name) (x.key.value, x.qty, x.design?.name),
  ];

  group('FT-077 AC-6 — designs proposés', () {
    blocTest<ForgeCubit, ForgeState>(
      'A saved design is offered for another printing, never applied',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          text: '4 Lightning Bolt (M11) 149',
          cards: [card('m11-149', 'Lightning Bolt', 'OB')],
          library: [alter, foil],
        );
        await c.openCard(const CardKey('m11-149'));
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(h.designs.loads, 1);
        expect(p.designsFor('OB'), [foil, alter]);
        expect(p.designCount(p.cards.single), 2);
        expect(p.cards.single.key, const CardKey('m11-149'));
        expect(p.cards.single.design, isNull);
        expect(p.open, const CardKey('m11-149'));
        expect(c.state.input.text, '4 Lightning Bolt (M11) 149');
        expect(p.modifiedCount, 0);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A perso line opens on its design; the indicator is hidden',
      build: () => h.build(),
      act: (c) => opened(
        c,
        text: '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]',
        cards: [bolt],
        library: [alter, foil],
      ),
      verify: (c) {
        final p = c.state.preview!;
        final x = p.cards.single;
        expect(x.key, const CardKey('perso-a1'));
        expect(x.design, alter);
        expect(x.code, '2X2 117');
        expect(x.thumbnailUrl, Uri.file('/designs/a1-front.png'));
        expect(p.designCount(x), 0);
        expect(p.modifiedCount, 0, reason: 'chargée telle quelle');
      },
    );
  });

  group('FT-077 AC-5 — importer et appliquer', () {
    blocTest<ForgeCubit, ForgeState>(
      'Importing then confirming applies the design to every copy',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(boltKey);
        await c.importDesign(landscape);
        final crop = c.state.preview!.crop!;
        expect(crop.sourcePath, landscape);
        expect(crop.frame, CropFrame.initial(const ImageSize(1200, 900)));
        expect(crop.cardName, 'Lightning Bolt');
        expect(crop.suggestedName, 'bolt-alter');
        expect(crop.applyTo, 4);
        await c.confirmCrop('Bolt alter');
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(h.designs.written, [
          (
            landscape,
            const CropRect(left: 278, top: 0, width: 644, height: 900),
          ),
        ]);
        expect(groups(c), [('perso-d1', 4, 'Bolt alter')]);
        expect(
          c.state.input.text,
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n1 Sol Ring (C21) 263',
        );
        expect(p.open, const CardKey('perso-d1'));
        expect(p.crop, isNull);
        expect(p.modifiedCount, 1);
        expect(p.designs.byName('Bolt alter')?.id, 'd1');
        expect(p.undo!.kind, PreviewUndoKind.designImported);
        expect(
          undoMessage(p.undo!),
          'Bolt alter appliquée à 4 exemplaires · ajoutée à Mes designs',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'With the counter at 2, the card is split perso / Scryfall',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(boltKey);
        c.setApplyCount(2);
        await c.importDesign(landscape);
        await c.confirmCrop('Bolt alter');
      },
      verify: (c) {
        expect(groups(c), [
          ('perso-d1', 2, 'Bolt alter'),
          ('2x2-117', 2, null),
        ]);
        expect(
          c.state.input.text,
          '2 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n'
          '2 Lightning Bolt (2X2) 117\n1 Sol Ring (C21) 263',
        );
        expect(c.state.preview!.modifiedCount, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Choosing a proposed design applies it to n copies',
      build: () => h.build(),
      act: (c) async {
        await opened(c, library: [alter]);
        await c.openCard(boltKey);
        c.setApplyCount(2);
        c.selectDesign(alter);
      },
      verify: (c) {
        expect(groups(c), [
          ('perso-a1', 2, 'Bolt alter'),
          ('2x2-117', 2, null),
        ]);
        expect(h.designs.written, isEmpty);
        expect(c.state.preview!.open, const CardKey('perso-a1'));
        expect(
          undoMessage(c.state.preview!.undo!),
          'Bolt alter appliquée à 2 exemplaires',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Undo after applying restores the decklist',
      build: () => h.build(),
      act: (c) async {
        await opened(c, library: [alter]);
        await c.openCard(boltKey);
        c.selectDesign(alter);
        c.undoPreview();
      },
      verify: (c) {
        expect(groups(c), [('2x2-117', 4, null)]);
        expect(c.state.input.text, deck);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Back to Scryfall merges with the Scryfall group; round trip = unmodified',
      build: () => h.build(),
      act: (c) async {
        await opened(c, library: [alter]);
        await c.openCard(boltKey);
        c.setApplyCount(2);
        c.selectDesign(alter);
        expect(c.state.preview!.applyTo, 2);
        c.revertToScryfall();
      },
      verify: (c) {
        expect(groups(c), [('2x2-117', 4, null)]);
        expect(c.state.input.text, deck);
        expect(c.state.preview!.modifiedCount, 0);
        expect(c.state.preview!.open, boltKey);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Cancelling the crop changes nothing',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(boltKey);
        await c.importDesign(landscape);
        c.cancelCrop();
      },
      verify: (c) {
        expect(c.state.preview!.crop, isNull);
        expect(c.state.input.text, deck);
        expect(h.designs.written, isEmpty);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Zoom and pan update the crop frame',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(boltKey);
        await c.importDesign(landscape);
        final f = c.state.preview!.crop!.frame;
        c.updateCrop(f.zoomed(2).panned(-1000, 0));
      },
      verify: (c) {
        final r = c.state.preview!.crop!.frame.rect;
        expect((r.left, r.width), (0, 322));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'An unreadable file is refused with a message',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(boltKey);
        await c.importDesign('/u/deck.txt');
      },
      verify: (c) {
        expect(c.state.preview!.crop, isNull);
        expect(c.state.preview!.notice, DesignNotice.unreadable);
        expect(
          designNoticeLabel(DesignNotice.unreadable),
          'Image illisible : choisissez un fichier PNG ou JPEG.',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A save failure leaves the deck untouched and says so',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(boltKey);
        await c.importDesign(landscape);
        h.designs.error = StateError('disque plein');
        await c.confirmCrop('Bolt alter');
      },
      verify: (c) {
        expect(c.state.input.text, deck);
        expect(c.state.preview!.notice, DesignNotice.saveFailed);
        expect(c.state.preview!.crop, isNull);
        expect(groups(c), [('2x2-117', 4, null)]);
        expect(
          designNoticeLabel(DesignNotice.saveFailed),
          "Impossible d'enregistrer l'image dans Mes designs.",
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A DFC takes a perso back as a second crop',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '4 Delver of Secrets (ISD) 51', cards: [delver]);
        await c.openCard(const CardKey('isd-51'));
        await c.importDesign(landscape);
        expect(c.state.preview!.crop!.dfc, isTrue);
        await c.importDesignBack('/u/delver-back.png');
        expect(
          c.state.preview!.crop!.back!.frame,
          CropFrame.initial(const ImageSize(1488, 2079)),
        );
        await c.confirmCrop('Delver alter');
      },
      verify: (c) {
        expect(h.designs.written.map((w) => w.$1), [
          landscape,
          '/u/delver-back.png',
        ]);
        expect(
          c.state.input.text,
          '4 Delver of Secrets (ISD) 51 [perso: Delver alter]',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Dropping an image on a tile opens its crop with the whole group',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.dropDesignOn(boltKey, landscape);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.open, boltKey);
        expect(p.crop!.applyTo, 4);
        expect(p.crop!.sourcePath, landscape);
      },
    );
  });

  group('FT-077 AC-7 — Mes designs', () {
    const used =
        '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n1 Sol Ring (C21) 263';

    blocTest<ForgeCubit, ForgeState>(
      'Renaming rewrites the suffixes of the open deck',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: used, library: [alter]);
        expect(await c.renameDesign(alter, 'Bolt alter v2'), isNull);
      },
      verify: (c) {
        expect(
          c.state.input.text,
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter v2]\n1 Sol Ring (C21) 263',
        );
        expect(groups(c), [('perso-a1', 4, 'Bolt alter v2')]);
        expect(h.designs.designs.single.name, 'Bolt alter v2');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A taken name is refused and nothing changes',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: used, library: [alter, foil]);
        expect(
          await c.renameDesign(alter, 'bolt FOIL-look'),
          DesignNameError.taken,
        );
      },
      verify: (c) {
        expect(c.state.input.text, used);
        expect(h.designs.designs.map((d) => d.name), [
          'Bolt alter',
          'Bolt foil-look',
        ]);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Deleting a used design reverts its copies to the line printing',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: used, library: [alter]);
        await c.deleteDesign(alter);
      },
      verify: (c) {
        expect(c.state.input.text, deck);
        expect(groups(c), [('2x2-117', 4, null)]);
        expect(h.designs.removed, ['a1']);
        expect(c.state.preview!.designs.designs, isEmpty);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Deleting an unused design leaves the decklist alone',
      build: () => h.build(),
      act: (c) async {
        await opened(c, library: [alter]);
        await c.deleteDesign(alter);
      },
      verify: (c) {
        expect(c.state.input.text, deck);
        expect(h.designs.removed, ['a1']);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Replacing the image goes through the crop, the decklist does not change',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: used, library: [alter]);
        await c.replaceDesignImage(alter, landscape);
        expect(c.state.preview!.crop!.replacing, alter);
        expect(c.state.preview!.crop!.suggestedName, 'Bolt alter');
        await c.confirmCrop('Bolt alter');
      },
      verify: (c) {
        expect(c.state.input.text, used);
        final x = c.state.preview!.cards.first;
        expect(x.design!.name, 'Bolt alter');
        expect(x.thumbnailUrl, Uri.file(x.design!.frontPath));
        expect(x.design!.id, isNot('a1'));
        expect(h.designs.designs, hasLength(1));
      },
    );

    test('usage counts copies of each design in the open deck', () async {
      final c = h.build();
      addTearDown(c.close);
      await opened(c, text: used, library: [alter, foil]);
      final p = c.state.preview!;
      expect(p.designUsage(alter), 4);
      expect(p.designUsage(foil), 0);
      expect(designUsageLabel(4), 'Dans ce deck · ×4');
      expect(designUsageLabel(0), 'Pas dans ce deck');
      expect(
        deleteDesignBody(alter, usage: 4, code: '2X2 117'),
        'Elle sert à 4 exemplaires de Lightning Bolt dans ce deck. Ils '
        "reviendront à l'impression Scryfall 2X2 117. L'image sera retirée "
        'de Mes designs pour tous les decks.',
      );
      expect(
        deleteDesignBody(foil, usage: 0, code: '2X2 117'),
        "L'image sera retirée de Mes designs pour tous les decks.",
      );
    });
  });

  group('FT-077 AC-8 — image manquante', () {
    const missing = '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]';

    blocTest<ForgeCubit, ForgeState>(
      'A perso line without its image shows Scryfall and is flagged',
      build: () => h.build(),
      act: (c) => opened(c, text: missing, cards: [bolt]),
      verify: (c) {
        final p = c.state.preview!;
        final x = p.cards.single;
        expect(x.key, boltKey);
        expect(x.design, isNull);
        expect(x.missingDesign, 'Bolt alter');
        expect(p.missingDesignCount, 1);
        expect(
          missingDesignsLabel(1, code: '2X2 117'),
          '1 image manquante — Forger utilisera 2X2 117',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Importing an image under that name restores the link',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: missing, cards: [bolt]);
        await c.openCard(boltKey);
        await c.importDesign(landscape);
        expect(c.state.preview!.crop!.suggestedName, 'Bolt alter');
        await c.confirmCrop('Bolt alter');
      },
      verify: (c) {
        final x = c.state.preview!.cards.single;
        expect(x.key, const CardKey('perso-d1'));
        expect(x.missingDesign, isNull);
        expect(c.state.input.text, missing);
        expect(c.state.preview!.missingDesignCount, 0);
      },
    );
  });

  group('FT-099 AC-3 — Garder CODE', () {
    const missing = '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]';

    blocTest<ForgeCubit, ForgeState>(
      'Keeping the printing drops the design suffix, panel stays closed',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: missing, cards: [bolt]);
        c.keepPrinting(boltKey);
      },
      verify: (c) {
        final p = c.state.preview!;
        final x = p.cards.single;
        expect(x.key, boltKey);
        expect(x.missingDesign, isNull);
        expect(p.missingDesignCount, 0);
        expect(c.state.input.text, '4 Lightning Bolt (2X2) 117');
        expect(p.open, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A card without a missing image is left alone',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.keepPrinting(boltKey);
      },
      verify: (c) => expect(c.state.input.text, deck),
    );
  });

  group('FT-077 — copy', () {
    test('indicator tooltip', () {
      expect(
        designCountTooltip(2),
        '2 designs perso pour cette carte — ouvrez-la pour les voir',
      );
      expect(
        designCountTooltip(1),
        '1 design perso pour cette carte — ouvrez-la pour le voir',
      );
    });

    test('crop status', () {
      expect(
        cropStatus(
          CropFrame.initial(const ImageSize(1200, 900)),
          upscale: true,
        ),
        'Paysage recadré en 63:88 : 644 × 900 px utiles, environ 260 ppp. '
        "L'upscale ×2 fera le reste.",
      );
      expect(
        cropStatus(
          CropFrame.initial(const ImageSize(2480, 3464)),
          upscale: true,
        ),
        'Déjà au format 63:88, 1000 ppp : rien à cadrer.',
      );
      expect(
        cropStatus(CropFrame.initial(const ImageSize(500, 700)), upscale: true),
        'Image petite : 500 × 700 px, environ 202 ppp. Conseillé : '
        "744 × 1039 px (300 ppp) ou plus. L'upscale compense en partie ; "
        "vous pouvez l'utiliser quand même.",
      );
      expect(
        cropStatus(
          CropFrame.initial(const ImageSize(500, 700)),
          upscale: false,
        ),
        'Image petite : 500 × 700 px, environ 202 ppp. Conseillé : '
        '744 × 1039 px (300 ppp) ou plus. Sans upscale sur mobile, elle sera '
        "floue à l'impression.",
      );
      expect(cropConfirmLabel(4), 'Enregistrer et appliquer à 4');
      expect(revertLabel, 'Revenir à Scryfall');
    });
  });
}
