import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-134 : « + », « − » et « Retirer du deck » depuis le panneau d'une
/// carte (AC-2 à AC-5, AC-9, AC-10).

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
      identity: oracle,
      thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
      set: key.split('-').first,
      number: key.split('-').last,
    );

Printing printing(String set, String number, String name) => Printing(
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

final bolt = card('2x2-117', 'Lightning Bolt', 'OB');
final boltM11 = card('m11-149', 'Lightning Bolt', 'OB');
final blade = card('cmm-641', 'Nadier’s Nightblade', 'ON');
final valki = card('khm-114', 'Valki, God of Lies', 'OV', dfc: true);
final sol = card('c21-263', 'Sol Ring', 'OS');

const deck =
    '4 Lightning Bolt (2X2) 117\n'
    '1 Nadier’s Nightblade (CMM) 641\n'
    '1 Valki, God of Lies (KHM) 114\n';

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  Future<ForgeCubit> opened(
    ForgeCubit c, {
    String text = deck,
    Map<CardKey, ResolvedCard>? resolved,
    Duplex duplex = Duplex.longEdge,
  }) async {
    await c.start();
    if (duplex != Duplex.longEdge) c.setDuplex(duplex);
    c.pasteText(text);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved:
                resolved ??
                {
                  for (final x in [bolt, boltM11, blade, valki, sol]) x.key: x,
                },
            notFound: const [],
          ),
        );
    when(() => h.printings.printings('OB', multilingual: false)).thenAnswer(
      (_) async => [
        printing('2x2', '117', 'Lightning Bolt'),
        printing('m11', '149', 'Lightning Bolt'),
      ],
    );
    await c.openPreview();
    return c;
  }

  List<String> places(ForgeCubit c, String groupId) => [
    for (final a in c.state.preview!.slotsOf(groupId)) a.label,
  ];

  ArtworkVariant variant(ForgeCubit c, String set) =>
      c.state.preview!.openVariants!.singleWhere((v) => v.set == set);

  group('FT-134 AC-2 — « + »', () {
    blocTest<ForgeCubit, ForgeState>(
      'Scenario: + ajoute un exemplaire ouvert (QB3)',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OB', 1);
        c.stepCardCopies('OB', 1);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.copyTotal('OB'), 5);
        expect(places(c, 'OB'), List.filled(5, '2X2 117'));
        expect(p.openCopy, const CopyRef('OB', 4));
        expect(
          c.state.input.text,
          '5 Lightning Bolt (2X2) 117\n'
          '1 Nadier’s Nightblade (CMM) 641\n'
          '1 Valki, God of Lies (KHM) 114\n',
        );
        expect(p.summary.cardCount, 7);
        expect(p.undo, isNull, reason: 'pas de message pour + / −');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'The new copy takes the art of the last copy, not of the open one',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OB', 3);
        c.selectVariant(variant(c, 'm11'));
        await c.openCopy('OB', 0);
        c.stepCardCopies('OB', 1);
      },
      verify: (c) {
        expect(places(c, 'OB'), [
          '2X2 117',
          '2X2 117',
          '2X2 117',
          'M11 149',
          'M11 149',
        ]);
        expect(c.state.preview!.openCopy, const CopyRef('OB', 4));
        expect(c.state.input.text, contains('3 Lightning Bolt (2X2) 117\n'));
        expect(c.state.input.text, contains('2 Lightning Bolt (M11) 149\n'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'From 1 to 2: the card becomes a fan, copy 2 is open',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(blade.key);
        c.stepCardCopies('ON', 1);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.copyTotal('ON'), 2);
        expect(places(c, 'ON'), ['CMM 641', 'CMM 641']);
        expect(p.openCopy, const CopyRef('ON', 1));
        expect(c.state.input.text, contains('2 Nadier’s Nightblade (CMM) 641'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A line without set keeps none: only the number changes',
      build: () => h.build(),
      act: (c) async {
        final named = ResolvedCard(
          key: const CardKey('name-Sol Ring'),
          name: 'Sol Ring',
          faces: [
            CardFace(
              side: FaceSide.front,
              imageUrl: Uri.parse('https://c/s.png'),
            ),
          ],
          identity: 'OS',
          set: 'c21',
          number: '263',
        );
        await opened(
          c,
          text: '1 Sol Ring\n4 Lightning Bolt (2X2) 117',
          resolved: {named.key: named, bolt.key: bolt},
        );
        await c.openCard(named.key);
        c.stepCardCopies('OS', 1);
      },
      verify: (c) =>
          expect(c.state.input.text, '2 Sol Ring\n4 Lightning Bolt (2X2) 117'),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-10 — A two-sided card: + adds a whole copy',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(valki.key);
        c.stepCardCopies('OV', 1);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.copyTotal('OV'), 2);
        expect(p.groupOf('OV').single.dfc, isTrue);
        expect(c.state.input.text, contains('2 Valki, God of Lies (KHM) 114'));
      },
    );
  });

  group('FT-134 AC-3 — « − »', () {
    blocTest<ForgeCubit, ForgeState>(
      'Scenario: − retire le dernier, l’ouvert reste (Q2)',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OB', 1);
        c.stepCardCopies('OB', -1);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.copyTotal('OB'), 3);
        expect(p.openCopy, const CopyRef('OB', 1));
        expect(c.state.input.text, startsWith('3 Lightning Bolt (2X2) 117\n'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Scenario: − sur l’exemplaire ouvert s’il est le dernier',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OB', 3);
        c.stepCardCopies('OB', -1);
      },
      verify: (c) => expect(c.state.preview!.openCopy, const CopyRef('OB', 2)),
    );

    blocTest<ForgeCubit, ForgeState>(
      '− removes the last art; its line disappears at 0',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OB', 3);
        c.selectVariant(variant(c, 'm11'));
        await c.openCopy('OB', 0);
        c.stepCardCopies('OB', -1);
      },
      verify: (c) {
        expect(places(c, 'OB'), List.filled(3, '2X2 117'));
        expect(c.state.input.text, isNot(contains('M11')));
        expect(c.state.input.text, startsWith('3 Lightning Bolt (2X2) 117\n'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'From 2 to 1: a single card again, open in full',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          text: '2 Lightning Bolt (2X2) 117\n1 Sol Ring (C21) 263',
        );
        await c.openCopy('OB', 1);
        c.stepCardCopies('OB', -1);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.copyTotal('OB'), 1);
        expect(p.slotsOf('OB'), isEmpty);
        expect(p.openCopy, isNull);
        expect(p.open, bolt.key);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Scenario: − sans effet à un exemplaire (QB1)',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(blade.key);
        c.stepCardCopies('ON', -1);
      },
      verify: (c) {
        expect(c.state.preview!.copyTotal('ON'), 1);
        expect(c.state.input.text, deck);
      },
    );
  });

  group('FT-134 AC-4 — « Retirer du deck »', () {
    blocTest<ForgeCubit, ForgeState>(
      'Scenario: retirer une carte puis annuler (QB5)',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(blade.key);
        c.removeCard('ON');
        final p = c.state.preview!;
        expect(p.groupOf('ON'), isEmpty);
        expect(p.open, isNull);
        expect(p.openCopy, isNull);
        expect(
          c.state.input.text,
          '4 Lightning Bolt (2X2) 117\n1 Valki, God of Lies (KHM) 114\n',
        );
        expect(p.undo?.kind, PreviewUndoKind.removed);
        expect(p.undo?.name, 'Nadier’s Nightblade');
        expect(p.summary.lineCount, 2);
        expect(p.summary.cardCount, 5);
        c.undoPreview();
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(c.state.input.text, deck);
        expect(p.groupOf('ON'), hasLength(1));
        expect(p.open, blade.key, reason: 'le panneau rouvert sur la carte');
        expect(p.undo, isNull);
        expect(p.summary.cardCount, 6);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A fanned card goes whole, with all its arts and places',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCopy('OB', 3);
        c.selectVariant(variant(c, 'm11'));
        c.removeCard('OB');
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.groupOf('OB'), isEmpty);
        expect(p.copySlots.containsKey('OB'), isFalse);
        expect(c.state.input.text, isNot(contains('Lightning Bolt')));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'Q3 — The only card of the deck cannot be removed',
      build: () => h.build(),
      act: (c) async {
        await opened(c, text: '4 Lightning Bolt (2X2) 117');
        await c.openCopy('OB', 0);
        expect(c.state.preview!.canRemoveCard('OB'), isFalse);
        c.removeCard('OB');
      },
      verify: (c) {
        expect(c.state.preview!.copyTotal('OB'), 4);
        expect(c.state.input.text, '4 Lightning Bolt (2X2) 117');
        expect(c.state.preview!.undo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-9 — A removed design is no longer cited by the decklist',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          text:
              '4 Lightning Bolt (2X2) 117\n'
              '1 Nadier’s Nightblade (CMM) 641 [perso: Blade alter]\n',
        );
        c.removeCard('ON');
      },
      verify: (c) {
        expect(c.state.input.text, '4 Lightning Bolt (2X2) 117\n');
        expect(persoNames(c.state.input.text!), isEmpty);
      },
    );
  });

  group('FT-134 AC-5 — le pied suit le plan d’impression', () {
    blocTest<ForgeCubit, ForgeState>(
      'Scenario: le pied suit le plan d’impression (Q1)',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        final p = c.state.preview!;
        expect(p.fill?.cards, 6);
        expect(p.fill?.sheets, 1);
        expect(p.fill?.free, p.fill!.perSheet - 6);
        c.stepCardCopies('OB', 1);
        expect(c.state.preview!.fill?.cards, 7);
        c.removeCard('OB');
      },
      verify: (c) {
        final fill = c.state.preview!.fill!;
        expect(fill.cards, 2);
        expect(fill.free, fill.perSheet - 2);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'A full last sheet gives 0 free slots (kept for the footer)',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        final per = c.state.preview!.fill!.perSheet;
        for (var i = 6; i < per; i++) {
          c.stepCardCopies('OB', 1);
        }
      },
      verify: (c) {
        final fill = c.state.preview!.fill!;
        expect(fill.free, 0);
        expect(fill.sheets, 1);
        expect(c.state.preview!.warnings.sheetFill, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'E4 — Without duplex a two-sided card takes two slots',
      build: () => h.build(),
      act: (c) => opened(c, duplex: Duplex.off),
      verify: (c) {
        final fill = c.state.preview!.fill!;
        expect(fill.cards, 6, reason: 'des exemplaires, pas des faces');
        expect(fill.free, fill.perSheet - 7, reason: 'Valki prend deux cases');
      },
    );
  });

  group('FT-134 Q8 — les jetons d’une carte retirée restent', () {
    const treasurePart = RelatedPart(
      id: 'p-treasure',
      name: 'Treasure',
      typeLine: 'Token Artifact — Treasure',
      component: 'token',
    );
    final maker = ResolvedCard(
      key: const CardKey('cmm-641'),
      name: 'Nadier’s Nightblade',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/n.png')),
      ],
      identity: 'ON',
      thumbnailUrl: Uri.parse('https://c/normal/n.jpg'),
      parts: const [treasurePart],
    );
    final treasure = ResolvedCard(
      key: const CardKey('tafr-15'),
      name: 'Treasure',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/t.png')),
      ],
      identity: 'OT',
      thumbnailUrl: Uri.parse('https://c/normal/t.jpg'),
      set: 'tafr',
      number: '15',
      kind: CardKind.token,
    );

    blocTest<ForgeCubit, ForgeState>(
      'Removing the creator keeps the token and writes the // Jetons section',
      build: () => h.build(),
      act: (c) async {
        when(
          () => h.tokens.resolve(
            any(),
            excludeIdentities: any(named: 'excludeIdentities'),
          ),
        ).thenAnswer((_) async => [treasure]);
        await opened(
          c,
          text: '4 Lightning Bolt (2X2) 117\n1 Nadier’s Nightblade (CMM) 641',
          resolved: {bolt.key: bolt, maker.key: maker},
        );
        await Future<void>.delayed(Duration.zero);
        expect(c.state.preview!.tokens, isNotEmpty);
        c.removeCard('ON');
      },
      verify: (c) {
        final text = c.state.input.text!;
        expect(text, startsWith('4 Lightning Bolt (2X2) 117\n'));
        expect(text, isNot(contains('Nadier')));
        expect(text, contains('// Jetons'));
        expect(text, contains('Treasure (TAFR) 15'));
        expect(c.state.preview!.tokens.map((t) => t.card.name), ['Treasure']);
      },
    );
  });

  group('FT-134 AC-10 — jetons inchangés', () {
    blocTest<ForgeCubit, ForgeState>(
      'stepCardCopies and removeCard ignore an unknown group',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.stepCardCopies('nope', 1);
        c.removeCard('nope');
      },
      verify: (c) => expect(c.state.input.text, deck),
    );
  });
}
