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

/// FT-123 : le panneau en catégories — ordre des impressions, « Déjà
/// appliqués », art exact, « Aux N » sur un design, repli (AC-1 à AC-5).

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

  List<String> applied(ForgeCubit c) => [
    for (final a in c.state.preview!.appliedArts) '${a.art.label} ×${a.qty}',
  ];

  group('FT-123 AC-1 — impressions dans l’ordre du catalogue', () {
    blocTest<ForgeCubit, ForgeState>(
      'The zoom stops of a card follow the catalogue, carried or not',
      build: () => h.build(),
      act: threeArts,
      verify: (c) {
        final p = c.state.preview!;
        // L'ordre du catalogue est celui de `openVariants` (FT-065 : tri
        // de l'app) ; l'impression de l'exemplaire ouvert (BLB 262) n'est
        // plus mise en tête, ni les impressions portées.
        final catalogue = [for (final v in p.openVariants!) v.key.value];
        expect(catalogue.first, isNot('blb-262'));
        expect([for (final v in p.zoomPrintings) v.key.value], catalogue);
      },
    );
  });

  group('FT-123 AC-2 — « Déjà appliqués »', () {
    blocTest<ForgeCubit, ForgeState>(
      'The arts of the other copies, with their count, in place order',
      build: () => h.build(),
      act: threeArts,
      verify: (c) => expect(applied(c), ['DSK 272 ×3', 'OTJ 272 ×4']),
    );

    blocTest<ForgeCubit, ForgeState>(
      'The art of the open copy is never listed',
      build: () => h.build(),
      act: (c) async {
        await threeArts(c);
        await c.openCopy('OP', 5);
      },
      verify: (c) => expect(applied(c), ['BLB 262 ×4', 'OTJ 272 ×4']),
    );

    blocTest<ForgeCubit, ForgeState>(
      'A custom design carried by another copy is listed',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '4 Lightning Bolt (2X2) 117', library: [alter]);
        await c.openCopy('OB', 1);
        c.selectDesign(alter);
        await c.openCopy('OB', 0);
      },
      verify: (c) => expect(applied(c), ['perso:a1 ×1']),
    );

    blocTest<ForgeCubit, ForgeState>(
      'Empty when every copy carries the same art',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OP', 3);
      },
      verify: (c) => expect(applied(c), isEmpty),
    );

    blocTest<ForgeCubit, ForgeState>(
      'Empty for a card in one copy',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.openCard(const CardKey('c21-263'));
      },
      verify: (c) => expect(applied(c), isEmpty),
    );
  });

  group('FT-123 AC-3 — l’art exact pour l’exemplaire ouvert', () {
    test(
      'A printing in an explicit language comes with its language',
      () async {
        final c = await opened(h.build());
        await c.openCopy('OP', 4);
        await settle();
        await c.setGroupLanguage(CardLanguage.fr);
        await settle();
        await c.openCopy('OP', 0);
        c.selectVariant(variant(c, 'blb'));
        await settle();
        expect(places(c)[0], 'BLB 262');
        c.applyArtToCopy(
          const CopyArt(print: CardKey('otj-272'), lang: CardLanguage.fr),
        );
        await settle();
        expect(places(c), [
          'OTJ 272 [fr]',
          ...times('OTJ 272', 3),
          'OTJ 272 [fr]',
          ...times('OTJ 272', 6),
        ]);
        final text = c.state.input.text!;
        expect(text, contains('2 Plains (OTJ) 272 [fr]'));
        expect(text, contains('9 Plains (OTJ) 272\n'));
        expect(text, isNot(contains('BLB')));
        final p = c.state.preview!;
        expect(p.openCopy, const CopyRef('OP', 0));
        expect(p.openCard?.explicitLang, CardLanguage.fr);
        expect(p.undo, isNull);
        await c.close();
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A custom design goes to the open copy only, without a message',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '4 Lightning Bolt (2X2) 117', library: [alter]);
        await c.openCopy('OB', 1);
        c.selectDesign(alter);
        await c.openCopy('OB', 3);
        c.applyArtToCopy(const CopyArt(design: 'a1'));
      },
      verify: (c) {
        expect(places(c, 'OB'), ['2X2 117', 'perso:a1', '2X2 117', 'perso:a1']);
        expect(c.state.input.text, contains('2 Lightning Bolt (2X2) 117\n'));
        expect(
          c.state.input.text,
          contains('2 Lightning Bolt (2X2) 117 [perso: Bolt alter]'),
        );
        expect(c.state.preview!.openCopy, const CopyRef('OB', 3));
        expect(c.state.preview!.undo, isNull);
      },
    );

    test('The art the open copy already carries changes nothing', () async {
      final c = h.build();
      await threeArts(c);
      final before = c.state;
      c.applyArtToCopy(const CopyArt(print: CardKey('blb-262')));
      expect(c.state, before);
      await c.close();
    });
  });

  group('FT-123 AC-4 — « Aux N » sur un design perso', () {
    blocTest<ForgeCubit, ForgeState>(
      'The design goes to every copy, with the message and Annuler',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '4 Lightning Bolt (2X2) 117', library: [alter]);
        await c.openCopy('OB', 2);
        c.applyDesignToAll(alter);
        final p = c.state.preview!;
        expect(places(c, 'OB'), times('perso:a1', 4));
        expect(
          c.state.input.text,
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]',
        );
        expect(p.undo!.kind, PreviewUndoKind.appliedToAll);
        expect(
          undoMessage(p.undo!),
          'Bolt alter appliquée aux 4 exemplaires de Lightning Bolt',
        );
        expect(p.openCopy, const CopyRef('OB', 2));
        c.undoPreview();
      },
      verify: (c) {
        expect(places(c, 'OB'), times('2X2 117', 4));
        expect(c.state.input.text, '4 Lightning Bolt (2X2) 117');
      },
    );
  });

  group('FT-123 AC-5 — repli des catégories', () {
    test('Nothing is collapsed when the app starts', () async {
      final c = h.build();
      expect(c.state.collapsed, isEmpty);
      await c.close();
    });

    test(
      'A category toggles, and stays across copies, cards and decks',
      () async {
        final c = await opened(h.build());
        await c.openCopy('OP', 2);
        c.toggleCategory(ArtCategory.printings);
        c.toggleCategory(ArtCategory.applied);
        expect(c.state.collapsed, {ArtCategory.printings, ArtCategory.applied});
        c.toggleCategory(ArtCategory.applied);
        expect(c.state.collapsed, {ArtCategory.printings});
        await c.stepCopy(1);
        c.openCard(const CardKey('c21-263'));
        expect(c.state.collapsed, {ArtCategory.printings});
        c.closeCard();
        c.pasteText('4 Lightning Bolt (2X2) 117');
        await c.openPreview();
        expect(c.state.collapsed, {ArtCategory.printings});
        await c.close();
      },
    );
  });
}
