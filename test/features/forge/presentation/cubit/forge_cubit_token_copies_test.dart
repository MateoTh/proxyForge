import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import 'forge_cubit_designs_test.dart' show bolt;
import 'forge_cubit_token_designs_test.dart'
    show treasure, treasure2, soldier, printing, gold, deck, tafr, tmkc;

/// FT-125 : les jetons dans la logique des exemplaires (AC-1 à AC-3, AC-5,
/// AC-6, AC-8).
const _tclb = CardKey('tclb-2');

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  Future<ForgeCubit> opened(
    String tokens, {
    bool duplex = false,
    List<Design> library = const [],
  }) async {
    final c = h.build();
    h.designs.designs.addAll(library);
    await c.start();
    c.pasteText('$deck\n// Jetons\n$tokens');
    final all = [bolt, treasure, treasure2, soldier];
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {for (final x in all) x.key: x},
            notFound: const [],
          ),
        );
    when(
      () => h.printings.printings('OT', multilingual: false),
    ).thenAnswer((_) async => [printing('tafr', '15'), printing('tclb', '2')]);
    when(() => h.printings.printings('OS', multilingual: false))
        .thenAnswer((_) async => [printing('tmkc', '3')]);
    await c.openPreview();
    if (!duplex) c.setTokenDuplex(false);
    return c;
  }

  List<String> places(ForgeCubit c) => [
    for (final a in c.state.preview!.slotsOf('OT')) a.label,
  ];

  String section(ForgeCubit c) {
    final text = c.state.input.text ?? '';
    return text.substring(text.indexOf('// Jetons') + '// Jetons\n'.length);
  }

  List<(String, int, bool)> treasures(ForgeCubit c) => [
    for (final t in c.state.preview!.tokens)
      if (t.card.name == 'Treasure') (t.key.value, t.card.qty, t.enabled),
  ];

  Future<void> pick(ForgeCubit c, CardKey key) async {
    final v = c.state.preview!.openVariants!.firstWhere((v) => v.key == key);
    c.selectVariant(v);
  }

  group('FT-125 AC-1 — places', () {
    test('Three copies, three places, like a card', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      final p = c.state.preview!;
      expect(places(c), ['TAFR 15', 'TAFR 15', 'TAFR 15']);
      expect(p.allCopiesSame('OT'), isTrue);
      expect(p.copyTotal('OT'), 3);
      await c.openFirstCopy(tafr);
      expect(c.state.preview!.openCopyRef, const CopyRef('OT', 0));
      expect(c.state.preview!.appliedArts, isEmpty);
      await c.close();
    });

    test('One copy: no places', () async {
      final c = await opened('1 Treasure (TAFR) 15');
      expect(places(c), isEmpty);
      await c.openFirstCopy(tafr);
      expect(c.state.preview!.openCopyRef, isNull);
      expect(c.state.preview!.open, tafr);
      await c.close();
    });
  });

  group('FT-125 AC-2 — choix par exemplaire', () {
    test('A printing changes the open copy only', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      expect(places(c), ['TAFR 15', 'TCLB 2', 'TAFR 15']);
      expect(treasures(c), [('tafr-15', 2, true), ('tclb-2', 1, true)]);
      expect(section(c), '2 Treasure (TAFR) 15\n1 Treasure (TCLB) 2\n');
      expect(c.state.preview!.openCopyRef, const CopyRef('OT', 1));
      expect(c.state.preview!.open, _tclb);
      final applied = c.state.preview!.appliedArts;
      expect([for (final a in applied) (a.art.label, a.qty)], [('TAFR 15', 2)]);
      await c.close();
    });

    test('A design changes the open copy only', () async {
      final c = await opened('3 Treasure (TAFR) 15', library: [gold]);
      await c.openCopy('OT', 2);
      c.selectDesign(gold);
      expect(places(c), ['TAFR 15', 'TAFR 15', 'perso:t1']);
      expect(
        section(c),
        '2 Treasure (TAFR) 15\n1 Treasure (TAFR) 15 [perso: Or]\n',
      );
      await c.close();
    });

    test('« Déjà appliqués » gives the exact art back', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      await c.openCopy('OT', 2);
      c.applyArtToCopy(const CopyArt(print: _tclb));
      expect(places(c), ['TAFR 15', 'TCLB 2', 'TCLB 2']);
      await c.close();
    });

    test('Apply to all, then undo', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      final before = c.state.input.text;
      c.applyToAllCopies();
      expect(places(c), ['TCLB 2', 'TCLB 2', 'TCLB 2']);
      expect(section(c), '3 Treasure (TCLB) 2\n');
      expect(c.state.preview!.undo?.kind, PreviewUndoKind.appliedToAll);
      c.undoPreview();
      expect(c.state.input.text, before);
      await c.close();
    });

    test('« Aux N » on a printing', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      await c.openCopy('OT', 0);
      final v = c.state.preview!.openVariants!.firstWhere(
        (v) => v.key == _tclb,
      );
      c.applyVariantToAll(v);
      expect(treasures(c), [('tclb-2', 3, true)]);
      await c.close();
    });

    test('The new art keeps the token check', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      c.setTokenGroupEnabled('OT', false);
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      expect(treasures(c), [('tafr-15', 2, false), ('tclb-2', 1, false)]);
      await c.close();
    });
  });

  group('FT-125 AC-3 — recto-verso', () {
    test('Pairs follow; the chosen back stays on the art', () async {
      final c = await opened(
        '3 Treasure (TAFR) 15\n3 Soldier (TMKC) 3',
        duplex: true,
      );
      c.setTokenBack(tafr, tmkc);
      await c.openFirstCopy(tafr);
      expect(c.state.preview!.openCopyRef, const CopyRef('OT', 0));
      await pick(c, _tclb);
      final p = c.state.preview!;
      expect(p.tokenPins[tafr], tmkc);
      expect(
        p.tokenPairings.fold(0, (n, x) => n + x.qty),
        3,
        reason: 'three physical cards',
      );
      expect(p.tokenPairings.where((x) => x.front == tafr).single.back, tmkc);
      expect(p.tokenPairings.any((x) => x.front == _tclb), isTrue);
      await c.close();
    });
  });

  group('FT-125 AC-5 — case de l\'éventail', () {
    test('Checks or unchecks every copy', () async {
      final c = await opened('3 Treasure (TAFR) 15\n1 Soldier (TMKC) 3');
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      c.setTokenGroupEnabled('OT', false);
      expect(treasures(c), [('tafr-15', 2, false), ('tclb-2', 1, false)]);
      expect(
        c.state.preview!.tokens.firstWhere((t) => t.key == tmkc).enabled,
        isTrue,
      );
      c.setTokenGroupEnabled('OT', true);
      expect(treasures(c), [('tafr-15', 2, true), ('tclb-2', 1, true)]);
      await c.close();
    });
  });

  group('FT-125 AC-6 — compteur de l\'éventail', () {
    test('« + » adds the last art, « − » removes the last copy', () async {
      final c = await opened('2 Treasure (TAFR) 15');
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      expect(places(c), ['TAFR 15', 'TCLB 2']);
      c.stepTokenGroup('OT', 1);
      expect(places(c), ['TAFR 15', 'TCLB 2', 'TCLB 2']);
      expect(section(c), '1 Treasure (TAFR) 15\n2 Treasure (TCLB) 2\n');
      c.stepTokenGroup('OT', -1);
      c.stepTokenGroup('OT', -1);
      expect(treasures(c), [('tafr-15', 1, true)]);
      expect(section(c), '1 Treasure (TAFR) 15\n');
      c.stepTokenGroup('OT', -1);
      expect(treasures(c), [('tafr-15', 1, true)], reason: 'never under 1');
      c.stepTokenGroup('OT', 1);
      expect(treasures(c), [('tafr-15', 2, true)]);
      await c.close();
    });
  });

  group('FT-125 AC-8 — ouverture depuis une paire', () {
    test('Opens the first copy of that art', () async {
      final c = await opened('3 Treasure (TAFR) 15');
      await c.openCopy('OT', 1);
      await pick(c, _tclb);
      c.closeCard();
      c.setTokenDuplex(true);
      await c.openFirstCopy(_tclb);
      expect(c.state.preview!.openCopyRef, const CopyRef('OT', 1));
      expect(c.state.preview!.open, _tclb);
      await c.close();
    });
  });
}
