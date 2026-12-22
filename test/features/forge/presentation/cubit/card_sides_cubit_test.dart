import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import 'forge_cubit_card_copies_test.dart' show blade, bolt, card, printing;

/// FT-139 AC-2, AC-3, AC-5 (Q8) : `setCardSides` ne touche que l'exemplaire
/// ouvert, et les autres gestes du panneau gardent les côtés de chacun.
final _valki = card('khm-114', 'Valki, God of Lies', 'OV', dfc: true);
final _valkiAlt = card('khm-286', 'Valki, God of Lies', 'OV', dfc: true);

const _deck =
    '2 Valki, God of Lies (KHM) 114\n'
    '1 Nadier’s Nightblade (CMM) 641\n';

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  Future<ForgeCubit> opened(
    ForgeCubit c, {
    String text = _deck,
    Duplex duplex = Duplex.longEdge,
  }) async {
    await c.start();
    if (duplex != Duplex.longEdge) c.setDuplex(duplex);
    c.pasteText(text);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer((i) async {
          final entries = i.positionalArguments.first as List<DeckEntry>;
          final byKey = {
            for (final x in [bolt, blade, _valki, _valkiAlt]) x.key: x,
          };
          return ResolveResult(
            resolved: {
              for (final e in entries)
                if (byKey[e.key] ?? (e.name.startsWith('Valki') ? _valki : null)
                    case final x?)
                  e.key: x,
            },
            notFound: const [],
          );
        });
    when(() => h.printings.printings('OV', multilingual: false)).thenAnswer(
      (_) async => [
        printing('khm', '114', 'Valki, God of Lies'),
        printing('khm', '286', 'Valki, God of Lies'),
      ],
    );
    await c.openPreview();
    return c;
  }

  Iterable<TwoSidedPrint?> sides(ForgeCubit c) =>
      c.state.preview!.groupOf('OV').map((g) => g.sides);

  ArtworkVariant alt(ForgeCubit c) =>
      c.state.preview!.openVariants!.singleWhere((v) => v.number == '286');

  const valki = 'Valki, God of Lies (KHM) 114';
  const alt286 = 'Valki, God of Lies (KHM) 286';
  const nadier = '1 Nadier’s Nightblade (CMM) 641\n';

  blocTest<ForgeCubit, ForgeState>(
    'Scenario: un seul exemplaire sur deux',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      final p = c.state.preview!;
      expect(
        c.state.input.text,
        '1 $valki [côtés: arrière]\n1 $valki\n$nadier',
      );
      expect(sides(c), [TwoSidedPrint.back, null]);
      expect(p.slotsOf('OV').map((a) => a.sides), [TwoSidedPrint.back, null]);
      expect(p.openCopy, const CopyRef('OV', 0));
      expect(p.openCard!.sides, TwoSidedPrint.back);
      expect(p.copyTotal('OV'), 2);
      expect(p.undo, isNull);
      expect(p.cardModified('OV'), isFalse);
      // L'autre exemplaire suit toujours le réglage.
      await c.openCopy('OV', 1);
      expect(c.state.preview!.openCard!.sides, isNull);
      await c.openCopy('OV', 0);
      c.setCardSides('OV', null);
    },
    verify: (c) {
      expect(c.state.input.text, _deck);
      expect(sides(c), [null]);
      expect(c.state.preview!.openCopy, const CopyRef('OV', 0));
      expect(c.state.preview!.openCard, isNotNull);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - the second copy: its place in the fan, its line after',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 1);
      c.setCardSides('OV', TwoSidedPrint.front);
    },
    verify: (c) {
      expect(c.state.input.text, '1 $valki\n1 $valki [côtés: avant]\n$nadier');
      expect(c.state.preview!.slotsOf('OV').map((a) => a.sides), [
        null,
        TwoSidedPrint.front,
      ]);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - copy after copy: equal lines join',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '3 $valki\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      await c.openCopy('OV', 2);
      c.setCardSides('OV', TwoSidedPrint.back);
      expect(
        c.state.input.text,
        '2 $valki [côtés: arrière]\n1 $valki\n$nadier',
      );
      expect(c.state.preview!.slotsOf('OV').map((a) => a.sides), [
        TwoSidedPrint.back,
        null,
        TwoSidedPrint.back,
      ]);
      await c.openCopy('OV', 1);
      c.setCardSides('OV', TwoSidedPrint.back);
    },
    verify: (c) =>
        expect(c.state.input.text, '3 $valki [côtés: arrière]\n$nadier'),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - a line without set and number gets them when it splits',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '2 Valki, God of Lies\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
    },
    verify: (c) => expect(
      c.state.input.text,
      '1 $valki [côtés: arrière]\n1 $valki\n$nadier',
    ),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - one copy: a line without set and number keeps its form',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '1 Valki, God of Lies\n4 Lightning Bolt (2X2) 117');
      c.setCardSides('OV', TwoSidedPrint.both);
    },
    verify: (c) => expect(
      c.state.input.text,
      '1 Valki, God of Lies [côtés: les deux]\n4 Lightning Bolt (2X2) 117',
    ),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-1 - written by hand: each line for its own copies',
    build: () => h.build(),
    act: (c) => opened(
      c,
      text: '1 $valki\n1 $alt286 [côtés: arrière]\n2 $valki [côtés: avant]\n',
    ),
    verify: (c) {
      final p = c.state.preview!;
      expect(p.groupOf('OV').map((g) => (g.number, g.qty, g.sides)), [
        ('114', 1, null),
        ('286', 1, TwoSidedPrint.back),
        ('114', 2, TwoSidedPrint.front),
      ]);
      expect(p.cardModified('OV'), isFalse);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    "Scenario: l'art change, les côtés restent",
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 1);
      c.setCardSides('OV', TwoSidedPrint.front);
      c.selectVariant(alt(c));
    },
    verify: (c) {
      expect(c.state.input.text, '1 $valki\n1 $alt286 [côtés: avant]\n$nadier');
      expect(c.state.preview!.openCard!.number, '286');
      expect(c.state.preview!.cardModified('OV'), isTrue);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - « Aux N »: the art for all, each keeps its sides; « Déjà '
    'appliqués » shows an art once',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '3 $valki\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      expect(c.state.preview!.appliedArts, isEmpty);
      expect(c.state.preview!.allCopiesSame('OV'), isFalse);
      expect(c.state.preview!.allCopiesSameArt('OV'), isTrue);
      c.applyVariantToAll(alt(c));
    },
    verify: (c) {
      expect(
        c.state.input.text,
        '1 $alt286 [côtés: arrière]\n2 $alt286\n$nadier',
      );
      expect(c.state.preview!.openCard!.sides, TwoSidedPrint.back);
      expect(c.state.preview!.undo!.kind, PreviewUndoKind.appliedToAll);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - « Appliquer aux N »: the open copy for all, sides too',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '3 $valki\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      c.applyToAllCopies();
      expect(c.state.input.text, '3 $valki [côtés: arrière]\n$nadier');
      expect(c.state.preview!.allCopiesSame('OV'), isTrue);
      c.undoPreview();
    },
    verify: (c) => expect(
      c.state.input.text,
      '1 $valki [côtés: arrière]\n2 $valki\n$nadier',
    ),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - an art already applied: the copy keeps its own sides',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '1 $valki\n1 $alt286 [côtés: arrière]\n$nadier');
      await c.openCopy('OV', 0);
      c.applyArtToCopy(c.state.preview!.appliedArts.single.art);
    },
    verify: (c) => expect(
      c.state.input.text,
      '1 $alt286\n1 $alt286 [côtés: arrière]\n$nadier',
    ),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - + and − change the line of the last copy',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      c.stepCardCopies('OV', 1);
      expect(
        c.state.input.text,
        '1 $valki [côtés: arrière]\n2 $valki\n$nadier',
      );
      c.stepCardCopies('OV', -1);
      c.stepCardCopies('OV', -1);
    },
    verify: (c) {
      expect(c.state.input.text, '1 $valki [côtés: arrière]\n$nadier');
      expect(sides(c), [TwoSidedPrint.back]);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - the last copy is the exception, its line above the other',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '3 $valki\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      await c.openCopy('OV', 2);
      c.setCardSides('OV', TwoSidedPrint.back);
      c.stepCardCopies('OV', -1);
    },
    verify: (c) => expect(
      c.state.input.text,
      '1 $valki [côtés: arrière]\n1 $valki\n$nadier',
    ),
  );

  final design = Design(
    id: 'v1',
    name: 'Alt',
    identity: 'OV',
    cardName: 'Valki, God of Lies',
    createdAt: DateTime.utc(2026, 12),
    frontPath: '/designs/v1-front.png',
    size: const ImageSize(644, 900),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - a design: the copy keeps its sides, deleted too',
    setUp: () => h.designs.designs.add(design),
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.front);
      c.selectDesign(design);
      expect(
        c.state.input.text,
        '1 $valki [perso: Alt] [côtés: avant]\n1 $valki\n$nadier',
      );
      expect(c.state.preview!.openCard!.sides, TwoSidedPrint.front);
      c.applyDesignToAll(design);
      expect(
        c.state.input.text,
        '1 $valki [perso: Alt] [côtés: avant]\n1 $valki [perso: Alt]\n$nadier',
      );
      await c.openCopy('OV', 0);
      await c.deleteDesign(design);
    },
    verify: (c) {
      expect(c.state.input.text, '1 $valki [côtés: avant]\n1 $valki\n$nadier');
      expect(sides(c), [TwoSidedPrint.front, null]);
      expect(c.state.preview!.openCard!.sides, TwoSidedPrint.front);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - a name-only line carrying a design: split once',
    setUp: () => h.designs.designs.add(design),
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '2 Valki, God of Lies [perso: Alt]\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.front);
    },
    verify: (c) => expect(
      c.state.input.text,
      '1 $valki [perso: Alt] [côtés: avant]\n1 $valki [perso: Alt]\n$nadier',
    ),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - the language of one copy, sides kept; rebuilt from the text',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '3 $valki\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.front);
      await c.setGroupLanguage(CardLanguage.fr);
    },
    verify: (c) {
      expect(
        c.state.input.text,
        '1 $valki [fr] [côtés: avant]\n2 $valki\n$nadier',
      );
      expect(sides(c), [TwoSidedPrint.front, null]);
      final open = c.state.preview!.openCard!;
      expect(
        (open.sides, open.explicitLang),
        (TwoSidedPrint.front, CardLanguage.fr),
      );
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - a split name-only line survives a change of preferred language',
    build: () => h.build(),
    act: (c) async {
      await opened(c, text: '2 Valki, God of Lies\n$nadier');
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.back);
      await c.setPreferredLanguage(CardLanguage.fr);
    },
    verify: (c) => expect(sides(c), [TwoSidedPrint.back, null]),
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - remove then undo',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 1);
      c.setCardSides('OV', TwoSidedPrint.front);
      c.removeCard('OV');
      expect(c.state.input.text, isNot(contains('côtés')));
      c.undoPreview();
    },
    verify: (c) {
      expect(sides(c), [null, TwoSidedPrint.front]);
      expect(c.state.input.text, contains('[côtés: avant]'));
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-5 - the footer follows, the setting then an exception',
    build: () => h.build(),
    act: (c) async {
      await opened(c, duplex: Duplex.off);
      expect(c.state.preview!.fill!.free, 13, reason: "A3 : 18 − (2 × 2 + 1)");
      await c.openCopy('OV', 0);
      c.setCardSides('OV', TwoSidedPrint.front);
      expect(c.state.preview!.fill!.free, 14, reason: 'un seul exemplaire');
      expect(c.state.preview!.fill!.cards, 3);
      c.setTwoSided(TwoSidedPrint.front);
      c.setCardSides('OV', TwoSidedPrint.both);
    },
    verify: (c) => expect(c.state.preview!.fill!.free, 14),
  );

  blocTest<ForgeCubit, ForgeState>(
    'an unknown card or the same value changes nothing',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      c.setCardSides('nope', TwoSidedPrint.front);
      c.setCardSides('ON', TwoSidedPrint.front);
      c.setCardSides('OV', null);
    },
    verify: (c) => expect(c.state.input.text, _deck),
  );

  test('exceptionTo: none when equal to the setting, or one-sided', () {
    PreviewCard of(TwoSidedPrint? sides, {bool dfc = true}) => PreviewCard(
      key: const CardKey('khm-114'),
      originalKey: const CardKey('khm-114'),
      name: 'Valki',
      set: 'khm',
      number: '114',
      qty: 1,
      dfc: dfc,
      sides: sides,
    );
    expect(
      of(TwoSidedPrint.front).exceptionTo(TwoSidedPrint.both),
      TwoSidedPrint.front,
    );
    expect(of(TwoSidedPrint.front).exceptionTo(TwoSidedPrint.front), isNull);
    expect(of(null).exceptionTo(TwoSidedPrint.front), isNull);
    expect(
      of(TwoSidedPrint.front, dfc: false).exceptionTo(TwoSidedPrint.both),
      isNull,
    );
  });
}
