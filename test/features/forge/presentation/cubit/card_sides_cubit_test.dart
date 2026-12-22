import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import 'forge_cubit_card_copies_test.dart' show blade, bolt, card, printing;

/// FT-139 AC-3 / AC-5 : `setCardSides`, et les autres gestes du panneau qui
/// gardent l'exception.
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

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - choosing writes the tag, « Selon le réglage » removes it',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      await c.openCopy('OV', 1);
      c.setCardSides('OV', TwoSidedPrint.front);
      expect(
        c.state.input.text,
        '2 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
        '1 Nadier’s Nightblade (CMM) 641\n',
      );
      expect(sides(c), [TwoSidedPrint.front]);
      expect(c.state.preview!.openCopy, const CopyRef('OV', 1));
      expect(c.state.preview!.undo, isNull);
      expect(c.state.preview!.cardModified('OV'), isFalse);
      c.setCardSides('OV', null);
    },
    verify: (c) {
      expect(c.state.input.text, _deck);
      expect(sides(c), [null]);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-2 - a line without set and number keeps its form',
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
    'AC-1 - written by hand on one art: every art of the card has it',
    build: () => h.build(),
    act: (c) => opened(
      c,
      text:
          '1 Valki, God of Lies (KHM) 114\n'
          '1 Valki, God of Lies (KHM) 286 [côtés: arrière]\n',
    ),
    verify: (c) => expect(sides(c), [TwoSidedPrint.back, TwoSidedPrint.back]),
  );

  blocTest<ForgeCubit, ForgeState>(
    'Scenario: deux arts, une exception',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      c.setCardSides('OV', TwoSidedPrint.front);
      await c.openCopy('OV', 1);
      c.selectVariant(alt(c));
    },
    verify: (c) {
      expect(
        c.state.input.text,
        startsWith(
          '1 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
          '1 Valki, God of Lies (KHM) 286 [côtés: avant]\n',
        ),
      );
      expect(sides(c), [TwoSidedPrint.front, TwoSidedPrint.front]);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - + keeps it; − on the only line that said it writes it back',
    build: () => h.build(),
    act: (c) async {
      await opened(
        c,
        text:
            '1 Valki, God of Lies (KHM) 114\n'
            '1 Valki, God of Lies (KHM) 286 [côtés: arrière]\n',
      );
      c.stepCardCopies('OV', 1);
      expect(
        c.state.input.text,
        endsWith('2 Valki, God of Lies (KHM) 286 [côtés: arrière]\n'),
      );
      c.stepCardCopies('OV', -1);
      c.stepCardCopies('OV', -1);
    },
    verify: (c) {
      expect(
        c.state.input.text,
        '1 Valki, God of Lies (KHM) 114 [côtés: arrière]\n',
      );
      expect(sides(c), [TwoSidedPrint.back]);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-3 - remove then undo',
    build: () => h.build(),
    act: (c) async {
      await opened(c);
      c.setCardSides('OV', TwoSidedPrint.front);
      c.removeCard('OV');
      expect(c.state.input.text, isNot(contains('côtés')));
      c.undoPreview();
    },
    verify: (c) {
      expect(sides(c), [TwoSidedPrint.front]);
      expect(c.state.input.text, contains('[côtés: avant]'));
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-5 - the footer follows, the setting then an exception',
    build: () => h.build(),
    act: (c) async {
      await opened(c, duplex: Duplex.off);
      expect(c.state.preview!.fill!.free, 13, reason: "A3 : 18 − (2 × 2 + 1)");
      c.setCardSides('OV', TwoSidedPrint.front);
      expect(c.state.preview!.fill!.free, 15);
      expect(c.state.preview!.fill!.cards, 3);
      c.setTwoSided(TwoSidedPrint.front);
      c.setCardSides('OV', TwoSidedPrint.both);
    },
    verify: (c) => expect(c.state.preview!.fill!.free, 13),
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
