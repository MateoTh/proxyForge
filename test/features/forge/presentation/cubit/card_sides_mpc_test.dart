import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/deck_copies.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_binding.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_image.dart';
import 'package:proxyforge/features/forge/domain/printed_sides.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/widgets/preview_grid.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/mpc_fakes.dart';
import 'forge_cubit_mpc_test.dart' show delver, printing, sol;
import 'forge_cubit_mpc_test.dart' as mpc show card;

/// FT-139 × FT-138 : les côtés à imprimer et l'art MPC d'un même exemplaire.
/// Chaque geste garde celui des deux qu'il ne change pas.
final _delverAlt = mpc.card(
  'mid-47',
  'Delver of Secrets // Insectile Aberration',
  'OD',
  faces: ['Delver of Secrets', 'Insectile Aberration'],
);

const _line = 'Delver of Secrets (ISD) 51';
const _alt = 'Delver of Secrets (MID) 47';
const _front = TwoSidedPrint.front;
const _back = TwoSidedPrint.back;

MpcImage _image(String id, String creator) =>
    mpcImage(id, name: 'Delver of Secrets', creator: creator);

void main() {
  late ForgeHarness h;

  setUp(() {
    h = ForgeHarness();
    h.mpc = MpcSupport(
      catalog: FakeMpcCatalog(
        results: {
          'Delver of Secrets': [_image('f1', 'Dom'), _image('f2', 'Lune')],
        },
      ),
      images: FakeMpcImages(),
    );
  });

  Future<ForgeCubit> opened(
    String text, {
    int copy = 0,
    List<Design> library = const [],
    bool catalog = true,
  }) async {
    if (!catalog) h.mpc = null;
    final c = h.build();
    addTearDown(c.close);
    h.designs.designs.addAll(library);
    await c.start();
    c.pasteText(text);
    when(() => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')))
        .thenAnswer(
          (_) async => ResolveResult(
            resolved: {
              for (final x in [delver, _delverAlt, sol]) x.key: x,
            },
            notFound: const [],
          ),
        );
    when(() => h.printings.printings('OD', multilingual: false)).thenAnswer(
      (_) async => [
        printing('isd', '51', 'Delver of Secrets'),
        printing('mid', '47', 'Delver of Secrets'),
      ],
    );
    await c.openPreview();
    await c.openCopy('OD', copy);
    if (catalog) await c.toggleMpc();
    return c;
  }

  PreviewState preview(ForgeCubit c) => c.state.preview!;
  String text(ForgeCubit c) => c.state.input.text!;
  List<String> places(ForgeCubit c) => [
    for (final a in preview(c).slotsOf('OD')) a.label,
  ];

  /// L'écran suit la decklist : relue, elle donne les mêmes groupes.
  Future<void> expectSameOnceRead(ForgeCubit c) async {
    List<(String, String, int)> groups() => [
      for (final g in preview(c).cards)
        (g.key.value, CopyArt.of(g).label, g.qty),
    ];
    final before = groups().toSet();
    c.closePreview();
    await c.openPreview();
    expect(groups().toSet(), before);
  }

  test('Sides, then an MPC art: the copy keeps its sides', () async {
    final c = await opened('2 $_line\n');
    c.setCardSides('OD', _back);
    c.applyMpc(_image('f1', 'Dom'));
    expect(text(c), '1 $_line [côtés: arrière] [mpc: f1 Dom]\n1 $_line\n');
    expect(preview(c).openCard!.sides, _back);
    expect(preview(c).openCard!.mpc!.id, 'f1');
    expect(preview(c).openCopyRef!.index, 0);
    await expectSameOnceRead(c);
  });

  test('An MPC art, then sides: the copy keeps its art', () async {
    final c = await opened('2 $_line\n');
    c.applyMpc(_image('f1', 'Dom'));
    c.setCardSides('OD', _front);
    expect(text(c), '1 $_line [côtés: avant] [mpc: f1 Dom]\n1 $_line\n');
    expect(preview(c).openCard!.mpcLabel, 'MPC · Dom');
    c.setCardSides('OD', null);
    expect(text(c), '1 $_line [mpc: f1 Dom]\n1 $_line\n');
    await expectSameOnceRead(c);
  });

  test('A single copy: only the suffix changes', () async {
    final c = await opened('1 $_line [mpc: f1 Dom]\n');
    c.setCardSides('OD', _front);
    expect(preview(c).cards.single.mpc!.id, 'f1');
    expect(preview(c).cards.single.sides, _front);
    await expectSameOnceRead(c);
    c.setCardSides('OD', null);
    expect(text(c), '1 $_line [mpc: f1 Dom]\n');
  });

  test('Two copies of one MPC art and other sides, two groups', () async {
    final c = await opened('2 $_line [mpc: f1 Dom]\n');
    c.setCardSides('OD', _back);
    expect(
      text(c),
      '1 $_line [côtés: arrière] [mpc: f1 Dom]\n1 $_line [mpc: f1 Dom]\n',
    );
    // La même image : rien d'autre « Déjà appliqué », un seul arrêt.
    expect(preview(c).appliedArts, isEmpty);
    expect(preview(c).allCopiesSameArt('OD'), isTrue);
    expect(preview(c).allCopiesSame('OD'), isFalse);
    expect(preview(c).zoomStops, hasLength(1));
    expect(
      PreviewGrid.legendOf(preview(c), 'OD', strings: const AppStringsFr()),
      'MPC · Dom · 1 arrière',
    );
    c.applyToAllCopies();
    expect(text(c), '2 $_line [côtés: arrière] [mpc: f1 Dom]\n');
  });

  test('« Aux N » on an MPC art: each copy keeps its sides', () async {
    final c = await opened('2 $_line\n');
    c.setCardSides('OD', _back);
    c.applyMpcToAll(_image('f2', 'Lune'));
    expect(
      text(c),
      '1 $_line [côtés: arrière] [mpc: f2 Lune]\n1 $_line [mpc: f2 Lune]\n',
    );
    expect(preview(c).openCard!.sides, _back);
  });

  test('A printing takes the art away, not the sides', () async {
    final c = await opened('2 $_line [mpc: f1 Dom]\n');
    c.setCardSides('OD', _back);
    c.selectVariant(
      preview(c).openVariants!.singleWhere((v) => v.set == 'mid'),
    );
    expect(text(c), '1 $_alt [côtés: arrière]\n1 $_line [mpc: f1 Dom]\n');
  });

  test('Its own printing joins the plain copy of the same sides', () async {
    final c = await opened(
      '1 $_line [mpc: f1 Dom] [côtés: avant]\n'
      '1 $_line\n1 $_line [côtés: avant]\n',
    );
    c.selectVariant(
      preview(c).openVariants!.singleWhere((v) => v.set == 'isd'),
    );
    expect(preview(c).copyTotal('OD'), 3);
    expect(places(c), ['ISD 51#front', 'ISD 51', 'ISD 51#front']);
    await expectSameOnceRead(c);
  });

  test('« Déjà appliqués » gives the art, the copy keeps its sides', () async {
    final c = await opened(
      '1 $_line [côtés: arrière]\n1 $_line [mpc: f1 Dom]\n',
    );
    c.applyArtToCopy(preview(c).appliedArts.single.art);
    expect(
      text(c),
      '1 $_line [côtés: arrière] [mpc: f1 Dom]\n1 $_line [mpc: f1 Dom]\n',
    );
    expect(preview(c).openCard!.sides, _back);
  });

  test('A design over an MPC line, given to a copy of other sides', () async {
    final design = Design(
      id: 'd1',
      name: 'Delver alter',
      identity: 'OD',
      cardName: 'Delver of Secrets',
      createdAt: DateTime.utc(2026, 12, 23),
      frontPath: '/designs/d1-front.png',
      size: const ImageSize(644, 900),
    );
    final c = await opened(
      '1 $_line [côtés: arrière]\n1 $_line [perso: Delver alter] [mpc: f1 Dom]\n',
      library: [design],
    );
    c.applyArtToCopy(preview(c).appliedArts.single.art);
    expect(preview(c).openCard!.design!.id, 'd1');
    expect(preview(c).openCard!.sides, _back);
    expect(places(c), ['perso:d1#back', 'perso:d1']);
    await expectSameOnceRead(c);
  });

  test('« + » and « − »: the line of the last copy, art and sides', () async {
    final c = await opened(
      '1 $_line [mpc: f1 Dom] [côtés: avant]\n1 $_line [mpc: f1 Dom]\n',
      copy: 1,
    );
    c.stepCardCopies('OD', 1);
    expect(
      text(c),
      '1 $_line [mpc: f1 Dom] [côtés: avant]\n2 $_line [mpc: f1 Dom]\n',
    );
    c
      ..stepCardCopies('OD', -1)
      ..stepCardCopies('OD', -1)
      ..stepCardCopies('OD', 1);
    expect(text(c), '2 $_line [mpc: f1 Dom] [côtés: avant]\n');
  });

  group('Without a catalog', () {
    const two = '1 $_line [mpc: aaa Dom]\n1 $_line [mpc: bbb Eve]\n';

    test('Sides leave each line its art', () async {
      final c = await opened(two, copy: 1, catalog: false);
      c.setCardSides('OD', _back);
      expect(
        text(c),
        '1 $_line [mpc: aaa Dom]\n1 $_line [côtés: arrière] [mpc: bbb Eve]\n',
      );
      expect(preview(c).appliedArts, isEmpty);
      expect(
        PreviewGrid.legendOf(preview(c), 'OD', strings: const AppStringsFr()),
        'ISD 51 · 1 arrière',
      );
      await expectSameOnceRead(c);
    });

    test('« Appliquer aux 2 » : the sides for all, each its art', () async {
      final c = await opened(two, copy: 1, catalog: false);
      c.setCardSides('OD', _back);
      c.applyToAllCopies();
      expect(
        text(c),
        '1 $_line [côtés: arrière] [mpc: aaa Dom]\n'
        '1 $_line [côtés: arrière] [mpc: bbb Eve]\n',
      );
    });

    test('Another printing for all: each its art and its sides', () async {
      final c = await opened(two, copy: 1, catalog: false);
      c.setCardSides('OD', _back);
      c.applyVariantToAll(
        preview(c).openVariants!.singleWhere((v) => v.set == 'mid'),
      );
      expect(
        text(c),
        '1 $_alt [mpc: aaa Dom]\n1 $_alt [côtés: arrière] [mpc: bbb Eve]\n',
      );
    });
  });

  test('Printed: copies, faces and exported decklist keep both', () {
    final entries = const DecklistParser()
        .parse(
          '1 $_line [côtés: arrière] [mpc: f1 Dom]\n1 $_line [mpc: f1 Dom]\n'
          '1 $_line [côtés: avant]\n',
        )
        .entries;
    final bound = bindMpc(entries, {delver.key: delver});
    expect(bound.entries.map((e) => e.sides), [_back, null, _front]);
    final specs = mergedCopies(bound.entries, bound.resolved);
    expect(specs.map((s) => (s.qty, s.sides)), [
      (1, _back),
      (1, null),
      (1, _front),
    ]);
    final art = bound.entries.first.key;
    expect(printedFaces(bound.entries, bound.resolved, TwoSidedPrint.front), {
      (art, FaceSide.back),
      (art, FaceSide.front),
      (const CardKey('isd-51'), FaceSide.front),
    });
    final written = printedDecklist(bound.entries, bound.resolved);
    expect(
      const DecklistParser()
          .parse(written)
          .entries
          .map((e) => (e.sides, e.mpc?.id)),
      [(_back, 'f1'), (null, 'f1'), (_front, null)],
    );
  });
}
