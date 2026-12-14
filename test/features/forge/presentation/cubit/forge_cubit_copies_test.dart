import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

import '../../../../support/forge_fakes.dart';

/// FT-122 : choisir l'art exemplaire par exemplaire (AC-2 à AC-7).

ResolvedCard card(String key, String name, String oracle) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
  ],
  identity: oracle,
  thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
  set: key.split('-').first,
  number: key.split('-').last,
);

Printing printing(String set, String number, {String name = 'Plains'}) =>
    Printing(
      set: set,
      setName: set.toUpperCase(),
      number: number,
      lang: 'en',
      name: name,
      printedName: null,
      artist: 'A',
      frameEffects: const [],
      releasedAt: DateTime(2024),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
      layout: 'normal',
    );

Map<String, Object?> localized(String set, String number) => {
  'object': 'card',
  'name': 'Plains',
  'printed_name': 'Plaine',
  'lang': 'fr',
  'set': set,
  'collector_number': number,
  'oracle_id': 'OP',
  'image_status': 'highres_scan',
  'layout': 'normal',
  'image_uris': {
    'normal': 'https://c/normal/$set-$number-fr.jpg',
    'large': 'https://c/large/$set-$number-fr.jpg',
  },
};

final plainsOtj = card('otj-272', 'Plains', 'OP');
final plainsBlb = card('blb-262', 'Plains', 'OP');
final sol = card('c21-263', 'Sol Ring', 'OS');
final bolt = card('2x2-117', 'Lightning Bolt', 'OB');

final alter = Design(
  id: 'a1',
  name: 'Bolt alter',
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '/designs/a1-front.png',
  size: const ImageSize(644, 900),
);

const deck = '11 Plains (OTJ) 272\n1 Sol Ring (C21) 263';

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    h.localized.cards.addAll({
      'otj/272/fr': localized('otj', '272'),
      'blb/262/fr': localized('blb', '262'),
    });
  });

  Future<ForgeCubit> opened(
    ForgeCubit c, {
    String text = deck,
    List<Design> library = const [],
  }) async {
    h.designs.designs.addAll(library);
    await c.start();
    c.pasteText(text);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {
              for (final x in [plainsOtj, plainsBlb, sol, bolt]) x.key: x,
            },
            notFound: const [],
          ),
        );
    when(() => h.printings.printings('OP', multilingual: false)).thenAnswer(
      (_) async => [
        printing('otj', '272'),
        printing('blb', '262'),
        printing('dsk', '272'),
        printing('dsk', '277'),
      ],
    );
    when(() => h.printings.printings('OB', multilingual: false)).thenAnswer(
      (_) async => [
        printing('2x2', '117', name: 'Lightning Bolt'),
        printing('m11', '149', name: 'Lightning Bolt'),
      ],
    );
    await c.openPreview();
    return c;
  }

  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  ArtworkVariant variant(ForgeCubit c, String set, [String? number]) =>
      c.state.preview!.openVariants!.singleWhere(
        (v) => v.set == set && (number == null || v.number == number),
      );

  /// Les places de [groupId], en codes lisibles (`OTJ 272`, `perso:a1`,
  /// `OTJ 272 [fr]`).
  List<String> places(ForgeCubit c, [String groupId = 'OP']) => [
    for (final a in c.state.preview!.slotsOf(groupId)) a.label,
  ];

  List<String> times(String code, int n) => List.filled(n, code);

  group('FT-122 AC-2 — construction des places', () {
    blocTest<ForgeCubit, ForgeState>(
      'One line of 11 gives 11 places on the same art',
      build: () => h.build(),
      act: (c) => opened(c),
      verify: (c) {
        final p = c.state.preview!;
        expect(places(c), times('OTJ 272', 11));
        expect(p.copyTotal('OP'), 11);
        expect(p.slotsOf('OS'), isEmpty, reason: 'une carte à 1 exemplaire');
        expect(p.openCopy, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A card already split follows the order of its lines',
      build: () => h.build(),
      act: (c) => opened(
        c,
        text: '4 Plains (OTJ) 272\n1 Sol Ring (C21) 263\n7 Plains (BLB) 262',
      ),
      verify: (c) =>
          expect(places(c), [...times('OTJ 272', 4), ...times('BLB 262', 7)]),
    );
  });

  group('FT-122 AC-3 — ouvrir et naviguer', () {
    blocTest<ForgeCubit, ForgeState>(
      'Opening copy 5 opens its group and loads the band',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 4);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.openCopy, const CopyRef('OP', 4));
        expect(p.open, const CardKey('otj-272'));
        expect(p.printings, PrintingsLoad.ready);
        expect(p.openVariants, isNotEmpty);
        expect(p.applyTo, 1, reason: 'un clic = l’exemplaire ouvert');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Stepping loops at both ends',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 10);
        await c.stepCopy(1);
        expect(c.state.preview!.openCopy, const CopyRef('OP', 0));
        await c.stepCopy(-1);
      },
      verify: (c) => expect(c.state.preview!.openCopy, const CopyRef('OP', 10)),
    );

    blocTest<ForgeCubit, ForgeState>(
      'Opening another card replaces the copy; closing clears it',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 2);
        await c.openCard(const CardKey('c21-263'));
        expect(c.state.preview!.openCopy, isNull);
        await c.openCopy('OP', 2);
        c.closeCard();
      },
      verify: (c) {
        expect(c.state.preview!.openCopy, isNull);
        expect(c.state.preview!.open, isNull);
      },
    );
  });

  group('FT-122 AC-4 — choisir une impression pour l’exemplaire ouvert', () {
    blocTest<ForgeCubit, ForgeState>(
      'Only the open copy changes, in place; the decklist follows',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 4);
        c.selectVariant(variant(c, 'blb'));
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(places(c), [
          ...times('OTJ 272', 4),
          'BLB 262',
          ...times('OTJ 272', 6),
        ]);
        expect(
          c.state.input.text,
          '10 Plains (OTJ) 272\n1 Plains (BLB) 262\n1 Sol Ring (C21) 263',
        );
        expect(p.openCopy, const CopyRef('OP', 4));
        expect(p.open, const CardKey('blb-262'));
        expect(p.modifiedCount, 1);
        expect(p.undo, isNull, reason: 'pas de message à l’unité');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Back to the original art restores the decklist byte for byte',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 4);
        c.selectVariant(variant(c, 'blb'));
        c.selectVariant(variant(c, 'otj'));
      },
      verify: (c) {
        expect(places(c), times('OTJ 272', 11));
        expect(c.state.input.text, deck);
        expect(c.state.preview!.modifiedCount, 0);
        expect(c.state.preview!.undo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Three arts: lines in order of first appearance, places kept',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        for (var i = 0; i < 4; i++) {
          await c.openCopy('OP', i);
          c.selectVariant(variant(c, 'blb'));
        }
        for (var i = 4; i < 7; i++) {
          await c.openCopy('OP', i);
          c.selectVariant(variant(c, 'dsk', '272'));
        }
      },
      verify: (c) {
        expect(places(c), [
          ...times('BLB 262', 4),
          ...times('DSK 272', 3),
          ...times('OTJ 272', 4),
        ]);
        expect(
          c.state.input.text,
          '4 Plains (BLB) 262\n3 Plains (DSK) 272\n4 Plains (OTJ) 272\n'
          '1 Sol Ring (C21) 263',
        );
        expect(c.state.preview!.modifiedCount, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A card in one copy keeps the FT-009 gesture',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '1 Plains (OTJ) 272\n1 Sol Ring (C21) 263');
        await c.openCard(const CardKey('otj-272'));
        c.selectVariant(variant(c, 'blb'));
      },
      verify: (c) {
        expect(c.state.input.text, '1 Plains (BLB) 262\n1 Sol Ring (C21) 263');
        expect(c.state.preview!.openCopy, isNull);
        expect(c.state.preview!.slotsOf('OP'), isEmpty);
      },
    );
  });

  group('FT-122 AC-5 — design et retour à Scryfall sur un exemplaire', () {
    blocTest<ForgeCubit, ForgeState>(
      'A design goes to the open copy only, then back to Scryfall',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '4 Lightning Bolt (2X2) 117', library: [alter]);
        await c.openCopy('OB', 1);
        c.selectDesign(alter);
        expect(places(c, 'OB'), ['2X2 117', 'perso:a1', '2X2 117', '2X2 117']);
        expect(
          c.state.input.text,
          '3 Lightning Bolt (2X2) 117\n'
          '1 Lightning Bolt (2X2) 117 [perso: Bolt alter]',
        );
        expect(c.state.preview!.undo!.qty, 1);
        expect(c.state.preview!.openCopy, const CopyRef('OB', 1));
        c.revertToScryfall();
      },
      verify: (c) {
        expect(places(c, 'OB'), times('2X2 117', 4));
        // Fin de ligne du gabarit gardée par rewriteCardLines (comme FT-080,
        // « Two groups of the same print and language merge »).
        expect(c.state.input.text, '4 Lightning Bolt (2X2) 117\n');
      },
    );
  });

  group('FT-122 AC-5, AC-7 — langue de l’exemplaire ouvert', () {
    test('The language goes to the open copy, which keeps its place', () async {
      final c = await opened(h.build());
      await c.openCopy('OP', 2);
      await settle();
      await c.setGroupLanguage(CardLanguage.fr);
      await settle();
      expect(
        c.state.input.text,
        '10 Plains (OTJ) 272\n1 Plains (OTJ) 272 [fr]\n1 Sol Ring (C21) 263',
      );
      expect(places(c), [
        'OTJ 272',
        'OTJ 272',
        'OTJ 272 [fr]',
        ...times('OTJ 272', 8),
      ]);
      final p = c.state.preview!;
      expect(p.openCopy, const CopyRef('OP', 2));
      expect(p.openCard?.explicitLang, CardLanguage.fr);
      await c.close();
    });

    test('A change of preferred language keeps every place', () async {
      final c = await opened(h.build());
      await c.openCopy('OP', 3);
      c.selectVariant(variant(c, 'blb'));
      await settle();
      await c.setPreferredLanguage(CardLanguage.fr);
      await settle();
      expect(places(c), [
        ...times('OTJ 272', 3),
        'BLB 262',
        ...times('OTJ 272', 7),
      ]);
      expect(c.state.preview!.openCopy, const CopyRef('OP', 3));
      await c.close();
    });
  });

  group('FT-122 AC-6 — appliquer à tous', () {
    Future<void> threeArts(ForgeCubit c) async {
      await opened(c);
      for (var i = 0; i < 4; i++) {
        await c.openCopy('OP', i);
        c.selectVariant(variant(c, 'blb'));
      }
      for (var i = 4; i < 7; i++) {
        await c.openCopy('OP', i);
        c.selectVariant(variant(c, 'dsk', '272'));
      }
      await c.openCopy('OP', 0);
    }

    blocTest<ForgeCubit, ForgeState>(
      '« Appliquer aux 11 exemplaires » gives the open art to every copy',
      build: () => h.build(),
      act: (c) async {
        await threeArts(c);
        expect(c.state.preview!.allCopiesSame('OP'), isFalse);
        c.applyToAllCopies();
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(places(c), times('BLB 262', 11));
        expect(c.state.input.text, '11 Plains (BLB) 262\n1 Sol Ring (C21) 263');
        expect(p.allCopiesSame('OP'), isTrue);
        expect(p.undo!.kind, PreviewUndoKind.appliedToAll);
        expect(
          undoMessage(p.undo!),
          'BLB 262 appliquée aux 11 exemplaires de Plains',
        );
        expect(p.openCopy, const CopyRef('OP', 0));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      '« Aux 11 » gives a printing to every copy, open copy unchanged',
      build: () => h.build(),
      act: (c) async {
        await threeArts(c);
        await c.openCopy('OP', 5);
        c.applyVariantToAll(variant(c, 'dsk', '277'));
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(places(c), times('DSK 277', 11));
        expect(p.openCopy, const CopyRef('OP', 5));
        expect(p.open, const CardKey('dsk-277'));
        expect(
          undoMessage(p.undo!),
          'DSK 277 appliquée aux 11 exemplaires de Plains',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Annuler restores the decklist, the places and the open copy',
      build: () => h.build(),
      act: (c) async {
        await threeArts(c);
        await c.openCopy('OP', 8);
        c.applyVariantToAll(variant(c, 'dsk', '277'));
        c.undoPreview();
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(places(c), [
          ...times('BLB 262', 4),
          ...times('DSK 272', 3),
          ...times('OTJ 272', 4),
        ]);
        expect(
          c.state.input.text,
          '4 Plains (BLB) 262\n3 Plains (DSK) 272\n4 Plains (OTJ) 272\n'
          '1 Sol Ring (C21) 263',
        );
        expect(p.openCopy, const CopyRef('OP', 8));
        expect(p.open, const CardKey('otj-272'));
        expect(p.undo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Navigating keeps the message; dismiss clears it',
      build: () => h.build(),
      act: (c) async {
        await threeArts(c);
        c.applyToAllCopies();
        await c.stepCopy(1);
        expect(c.state.preview!.undo, isNotNull);
        c.dismissUndo();
      },
      verify: (c) => expect(c.state.preview!.undo, isNull),
    );

    blocTest<ForgeCubit, ForgeState>(
      'No effect when every copy already carries the art',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 0);
        c.applyToAllCopies();
        c.applyVariantToAll(variant(c, 'otj'));
      },
      verify: (c) {
        expect(c.state.input.text, deck);
        expect(c.state.preview!.undo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'No effect on a card in one copy',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '1 Plains (OTJ) 272');
        await c.openCard(const CardKey('otj-272'));
        c.applyToAllCopies();
        c.applyVariantToAll(variant(c, 'blb'));
      },
      verify: (c) {
        expect(c.state.input.text, '1 Plains (OTJ) 272');
        expect(c.state.preview!.undo, isNull);
      },
    );
  });

  group('FT-122 AC-8 — verso par exemplaire', () {
    blocTest<ForgeCubit, ForgeState>(
      'Flipping one copy flips it alone',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.toggleCopyFace(const CopyRef('OP', 3));
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.isCopyFlipped(const CopyRef('OP', 3)), isTrue);
        expect(p.isCopyFlipped(const CopyRef('OP', 4)), isFalse);
      },
    );
  });
}
