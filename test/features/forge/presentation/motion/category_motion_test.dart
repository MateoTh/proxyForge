import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/printings_sheet.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_icons.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/art_category.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printing_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printings_panel.dart';

import '../../../../support/motion.dart';

/// FT-128 L1, AC-7 et AC-10 : MA3, les catégories repliables.
///
/// Desktop (R6) : repli en 300 ms — chevron demi-tour 0–200, vignettes
/// effacées 0–100, largeur → 36 de 100 à 300, bande repliée (titre
/// vertical, fond `sf2`) en fondu de 200 à 300 ; les voisines suivent ;
/// dépliage : séquence inverse. Téléphone : la hauteur se réduit jusqu'à la
/// ligne de titre (36, P9), le chevron fait un quart de tour (bas ↔
/// droite). Moins de mouvement : chevron et taille sans transition, seuls
/// les contenus se fondent en 100 ms.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _applied = ArtCategory.applied;
const _printings = ArtCategory.printings;

PreviewCard _plains(String key, int qty) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: const CardKey('otj-272'),
    name: 'Plains',
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    identity: 'OP',
  );
}

Printing _printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Plains',
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

/// Plains 4 × BLB 262, 3 × DSK 272, 4 × OTJ 272, exemplaire 1 ouvert :
/// « Cet exemplaire », « Déjà appliqués » (2), « Impressions » (4).
final _preview = PreviewState(
  summary: const RunSummary(lineCount: 3, cardCount: 11),
  cards: [_plains('blb-262', 4), _plains('dsk-272', 3), _plains('otj-272', 4)],
  open: const CardKey('blb-262'),
  openCopy: const CopyRef('OP', 0),
  catalogs: {
    'OP': [
      _printing('otj', '272'),
      _printing('blb', '262'),
      _printing('dsk', '272'),
      _printing('dsk', '277'),
    ],
  },
  printings: PrintingsLoad.ready,
);

var _toggles = 0;

/// Le panneau (ou la feuille) et l'état des catégories, que le clic change
/// tout de suite (comme le Cubit).
class _Harness extends StatefulWidget {
  const _Harness({
    super.key,
    required this.phone,
    required this.collapsed,
    required this.thumbs,
  });

  final bool phone;
  final Set<ArtCategory> collapsed;
  final SyncThumbs thumbs;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late Set<ArtCategory> _collapsed = widget.collapsed;

  void _toggle(ArtCategory c) => setState(() {
    _toggles++;
    _collapsed = _collapsed.contains(c)
        ? ({..._collapsed}..remove(c))
        : {..._collapsed, c};
  });

  @override
  Widget build(BuildContext context) {
    if (widget.phone) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: PrintingsSheet(
          preview: _preview,
          thumbnailImage: widget.thumbs.call,
          onClose: () {},
          onSelect: (_) {},
          onRetry: () {},
          collapsed: _collapsed,
          onToggleCategory: _toggle,
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: PrintingsPanel(
        preview: _preview,
        thumbnailImage: widget.thumbs.call,
        onClose: () {},
        onSelect: (_) {},
        onRetry: () {},
        collapsed: _collapsed,
        onToggleCategory: _toggle,
      ),
    );
  }
}

Future<void> _pump(
  WidgetTester tester, {
  bool phone = false,
  Set<ArtCategory> collapsed = const {},
}) async {
  tester.view.physicalSize = phone
      ? const Size(390, 844)
      : const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _toggles = 0;
  final thumbs = await SyncThumbs.create(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      home: Scaffold(
        body: _Harness(
          // Un nouvel état à chaque montage.
          key: UniqueKey(),
          phone: phone,
          collapsed: collapsed,
          thumbs: thumbs,
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Clic sur l'en-tête d'une catégorie (titre déplié ou bande repliée), puis
/// l'image où l'animation démarre.
Future<void> _toggle(
  WidgetTester tester,
  ArtCategory cat, {
  bool phone = false,
}) async {
  if (phone) {
    await tester.tap(find.byKey(MobileKeys.sheetCategory(cat)));
  } else {
    await tester.tapAt(
      tester.getTopLeft(find.byKey(ForgeKeys.categoryFold(cat))) +
          const Offset(12, 10),
    );
  }
  await tester.pump();
}

double _angle(WidgetTester tester, Key key) {
  final m = tester.widget<Transform>(find.byKey(key)).transform;
  return math.atan2(m.entry(1, 0), m.entry(0, 0));
}

double _opacity(WidgetTester tester, Key key) =>
    tester.widget<Opacity>(find.byKey(key)).opacity;

double _width(WidgetTester tester, ArtCategory cat) =>
    tester.getSize(find.byKey(ForgeKeys.categoryFold(cat))).width;

/// Écart entre « Déjà appliqués » et l'en-tête d'« Impressions » qui la
/// suit.
double _gapAfterApplied(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const ValueKey('printings-head'))).dx -
    tester.getTopRight(find.byKey(ForgeKeys.categoryFold(_applied))).dx;

double _height(WidgetTester tester, ArtCategory cat) =>
    tester.getSize(find.byKey(MobileKeys.sheetCategoryBody(cat))).height;

Finder _inCategory(ArtCategory c, Finder f) =>
    find.descendant(of: find.byKey(ForgeKeys.category(c)), matching: f);

void main() {
  group('FT-128 AC-7 — MA3 desktop', () {
    testWidgets('collapse: chevron 0–200, tiles 0–100, width → 36 from 100 '
        'to 300, strip fades in 200–300, the neighbour follows', (
      tester,
    ) async {
      await _pump(tester);
      final w0 = _width(tester, _applied);
      expect(w0, greaterThan(100));
      expect(_gapAfterApplied(tester), 16);
      await _toggle(tester, _applied);
      // L'état final est appliqué au clic.
      expect(_toggles, 1);

      await tester.pump(ms(50));
      expect(
        _opacity(tester, ForgeKeys.categoryTiles(_applied)),
        closeTo(1 - _curve(0.5), 0.02),
      );
      expect(
        _angle(tester, ForgeKeys.categoryChevron(_applied)),
        closeTo(math.pi * _curve(0.25), 0.03),
      );
      expect(_width(tester, _applied), w0);
      expect(_opacity(tester, ForgeKeys.categoryStrip(_applied)), 0);

      await tester.pump(ms(100)); // 150
      expect(_opacity(tester, ForgeKeys.categoryTiles(_applied)), 0);
      expect(
        _width(tester, _applied),
        closeTo(w0 - (w0 - 36) * _curve(0.25), 0.5),
      );
      expect(
        _angle(tester, ForgeKeys.categoryChevron(_applied)),
        closeTo(math.pi * _curve(0.75), 0.03),
      );
      expect(_gapAfterApplied(tester), closeTo(16, 0.01));

      await tester.pump(ms(100)); // 250
      expect(
        _opacity(tester, ForgeKeys.categoryStrip(_applied)),
        closeTo(_curve(0.5), 0.02),
      );
      expect(
        _width(tester, _applied),
        closeTo(w0 - (w0 - 36) * _curve(0.75), 0.5),
      );
      expect(_gapAfterApplied(tester), closeTo(16, 0.01));

      await tester.pump(ms(50)); // 300 : au repos
      await tester.pump();
      expect(find.byKey(ForgeKeys.category(_applied)), findsOneWidget);
      expect(
        tester.getSize(find.byKey(ForgeKeys.category(_applied))).width,
        36,
      );
      expect(find.byType(CollapsedCategory), findsOneWidget);
      expect(_inCategory(_applied, find.text('2')), findsOneWidget);
      expect(find.byKey(ForgeKeys.categoryChevron(_applied)), findsNothing);
      expect(_gapAfterApplied(tester), 16);
    });

    testWidgets('expand: the reverse sequence (strip 0–100, width 0–200, '
        'chevron 100–300, tiles 200–300)', (tester) async {
      await _pump(tester);
      final w0 = _width(tester, _applied);
      await _pump(tester, collapsed: {_applied});
      expect(_width(tester, _applied), 36);
      await _toggle(tester, _applied);

      await tester.pump(ms(50));
      expect(
        _opacity(tester, ForgeKeys.categoryStrip(_applied)),
        closeTo(1 - _curve(0.5), 0.02),
      );
      expect(
        _width(tester, _applied),
        closeTo(36 + (w0 - 36) * _curve(0.25), 0.5),
      );
      expect(
        _angle(tester, ForgeKeys.categoryChevron(_applied)),
        closeTo(math.pi, 0.01),
      );

      await tester.pump(ms(100)); // 150
      expect(
        _width(tester, _applied),
        closeTo(36 + (w0 - 36) * _curve(0.75), 0.5),
      );
      expect(
        _angle(tester, ForgeKeys.categoryChevron(_applied)),
        closeTo(math.pi * (1 - _curve(0.25)), 0.03),
      );
      expect(_opacity(tester, ForgeKeys.categoryTiles(_applied)), 0);

      await tester.pump(ms(100)); // 250
      expect(_width(tester, _applied), closeTo(w0, 0.01));
      expect(
        _opacity(tester, ForgeKeys.categoryTiles(_applied)),
        closeTo(_curve(0.5), 0.02),
      );

      await tester.pump(ms(50)); // 300 : au repos
      await tester.pump();
      expect(find.byKey(ForgeKeys.category(_applied)), findsOneWidget);
      expect(find.byType(CollapsedCategory), findsNothing);
      expect(_width(tester, _applied), w0);
      expect(_opacity(tester, ForgeKeys.categoryTiles(_applied)), 1);
      expect(find.byKey(ForgeKeys.categoryChevron(_applied)), findsNothing);
    });

    testWidgets('two collapsed neighbours: the gap goes from 16 to 1 with '
        'the width', (tester) async {
      await _pump(tester, collapsed: {_printings});
      double gap() =>
          tester.getTopLeft(find.byKey(ForgeKeys.category(_printings))).dx -
          tester.getTopRight(find.byKey(ForgeKeys.categoryFold(_applied))).dx;
      expect(gap(), 16);
      await _toggle(tester, _applied);
      await tester.pump(ms(200));
      expect(gap(), closeTo(16 - 15 * _curve(0.5), 0.05));
      await tester.pump(ms(100));
      await tester.pump();
      expect(gap(), 1);
    });

    testWidgets('Impressions (built on demand): tiles fade out 0–100, then '
        'the title row folds to the strip', (tester) async {
      await _pump(tester);
      expect(find.byType(PrintingTile), findsNWidgets(4));
      await tester.tap(find.byKey(ForgeKeys.categoryToggle(_printings)));
      await tester.pump();
      await tester.pump(ms(50));
      expect(
        _opacity(tester, ForgeKeys.categoryTiles(_printings)),
        closeTo(1 - _curve(0.5), 0.02),
      );
      expect(
        _angle(tester, ForgeKeys.categoryChevron(_printings)),
        closeTo(math.pi * _curve(0.25), 0.03),
      );
      await tester.pump(ms(100)); // 150
      expect(find.byType(PrintingTile), findsNothing);
      expect(find.byKey(ForgeKeys.categoryFold(_printings)), findsOneWidget);
      expect(
        _angle(tester, ForgeKeys.categoryChevron(_printings)),
        closeTo(math.pi * _curve(0.75), 0.03),
      );
      await tester.pump(ms(150));
      await tester.pump();
      expect(
        tester.getSize(find.byKey(ForgeKeys.category(_printings))).width,
        36,
      );
      // Et dans l'autre sens : la liste revient à 200 ms, vignettes en
      // fondu jusqu'à 300.
      await _toggle(tester, _printings);
      await tester.pump(ms(150));
      expect(find.byType(PrintingTile), findsNothing);
      await tester.pump(ms(100)); // 250
      expect(find.byType(PrintingTile), findsNWidgets(4));
      expect(
        _opacity(tester, ForgeKeys.categoryTiles(_printings)),
        closeTo(_curve(0.5), 0.02),
      );
      await tester.pump(ms(50));
      await tester.pump();
      expect(find.byType(CollapsedCategory), findsNothing);
      expect(_opacity(tester, ForgeKeys.categoryTiles(_printings)), 1);
    });

    testWidgets('AC-10: a second click during the fold restarts from the '
        'shown width towards the new target', (tester) async {
      await _pump(tester);
      final w0 = _width(tester, _applied);
      await _toggle(tester, _applied);
      await tester.pump(ms(150));
      final shown = _width(tester, _applied);
      expect(shown, lessThan(w0));
      await _toggle(tester, _applied);
      expect(_toggles, 2);
      expect(_width(tester, _applied), closeTo(shown, 0.5));
      await tester.pump(ms(20));
      expect(_width(tester, _applied), greaterThan(shown));
      await tester.pump(ms(300));
      await tester.pump();
      expect(_width(tester, _applied), w0);
      expect(find.byType(CollapsedCategory), findsNothing);
      expect(_opacity(tester, ForgeKeys.categoryTiles(_applied)), 1);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): chevron and width at once, '
          'contents fade in 100 ms', (tester) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await _pump(tester);
        final w0 = _width(tester, _applied);
        await _toggle(tester, _applied);
        expect(_width(tester, _applied), 36);
        expect(
          _angle(tester, ForgeKeys.categoryChevron(_applied)),
          closeTo(math.pi, 0.01),
        );
        await tester.pump(ms(50));
        expect(
          _opacity(tester, ForgeKeys.categoryStrip(_applied)),
          closeTo(_curve(0.5), 0.02),
        );
        await tester.pump(ms(50));
        await tester.pump();
        expect(find.byType(CollapsedCategory), findsOneWidget);
        expect(find.byKey(ForgeKeys.categoryChevron(_applied)), findsNothing);

        await _toggle(tester, _applied);
        expect(_width(tester, _applied), w0);
        await tester.pump(ms(50));
        expect(
          _opacity(tester, ForgeKeys.categoryTiles(_applied)),
          closeTo(_curve(0.5), 0.02),
        );
        await tester.pump(ms(50));
        await tester.pump();
        expect(find.byType(CollapsedCategory), findsNothing);
        expect(_opacity(tester, ForgeKeys.categoryTiles(_applied)), 1);
      });
    }
  });

  group('FT-128 AC-7 — MA3 téléphone', () {
    testWidgets('collapse: height → title row, chevron a quarter turn '
        '(down → right)', (tester) async {
      await _pump(tester, phone: true);
      final h0 = _height(tester, _applied);
      expect(h0, greaterThan(40));
      final head = tester.getSize(
        find.byKey(MobileKeys.sheetCategory(_applied)),
      );
      expect(head.height, 36);
      await _toggle(tester, _applied, phone: true);
      expect(_toggles, 1);

      await tester.pump(ms(50));
      expect(
        _opacity(tester, MobileKeys.sheetCategoryTiles(_applied)),
        closeTo(1 - _curve(0.5), 0.02),
      );
      expect(
        _angle(tester, MobileKeys.sheetCategoryChevron(_applied)),
        closeTo(-math.pi / 2 * _curve(0.25), 0.03),
      );
      expect(_height(tester, _applied), h0);

      await tester.pump(ms(100)); // 150
      expect(_height(tester, _applied), closeTo(h0 * (1 - _curve(0.25)), 0.5));
      await tester.pump(ms(100)); // 250
      expect(_height(tester, _applied), closeTo(h0 * (1 - _curve(0.75)), 0.5));
      expect(
        _angle(tester, MobileKeys.sheetCategoryChevron(_applied)),
        closeTo(-math.pi / 2, 0.01),
      );

      await tester.pump(ms(50)); // 300 : au repos
      await tester.pump();
      expect(find.byKey(MobileKeys.sheetCategoryBody(_applied)), findsNothing);
      expect(find.byKey(MobileKeys.sheetApplied(0)), findsNothing);
      expect(_angle(tester, MobileKeys.sheetCategoryChevron(_applied)), 0);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.sheetCategory(_applied)),
          matching: find.byIcon(ForgeIcons.chevRight),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byKey(MobileKeys.sheetCategory(_applied))).height,
        36,
      );
    });

    testWidgets('expand: height 0–200, chevron 100–300, tiles 200–300', (
      tester,
    ) async {
      await _pump(tester, phone: true);
      final h0 = _height(tester, _applied);
      await _pump(tester, phone: true, collapsed: {_applied});
      await _toggle(tester, _applied, phone: true);
      await tester.pump(ms(50));
      expect(_height(tester, _applied), closeTo(h0 * _curve(0.25), 0.5));
      expect(_opacity(tester, MobileKeys.sheetCategoryTiles(_applied)), 0);
      await tester.pump(ms(100)); // 150
      expect(
        _angle(tester, MobileKeys.sheetCategoryChevron(_applied)),
        closeTo(-math.pi / 2 * (1 - _curve(0.25)), 0.03),
      );
      await tester.pump(ms(100)); // 250
      expect(_height(tester, _applied), closeTo(h0, 0.01));
      expect(
        _opacity(tester, MobileKeys.sheetCategoryTiles(_applied)),
        closeTo(_curve(0.5), 0.02),
      );
      await tester.pump(ms(50));
      await tester.pump();
      expect(_height(tester, _applied), h0);
      expect(find.byKey(MobileKeys.sheetApplied(0)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.sheetCategory(_applied)),
          matching: find.byIcon(ForgeIcons.chevDown),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Impressions grid: fades out 0–100, fades back in 200–300', (
      tester,
    ) async {
      await _pump(tester, phone: true);
      expect(find.byType(PrintingTile), findsWidgets);
      await _toggle(tester, _printings, phone: true);
      await tester.pump(ms(50));
      expect(
        tester
            .widget<SliverOpacity>(find.byKey(MobileKeys.sheetGridFade))
            .opacity,
        closeTo(1 - _curve(0.5), 0.02),
      );
      await tester.pump(ms(100));
      expect(find.byType(PrintingTile), findsNothing);
      await tester.pump(ms(200));
      await _toggle(tester, _printings, phone: true);
      await tester.pump(ms(150));
      expect(find.byType(PrintingTile), findsNothing);
      await tester.pump(ms(100)); // 250
      expect(
        tester
            .widget<SliverOpacity>(find.byKey(MobileKeys.sheetGridFade))
            .opacity,
        closeTo(_curve(0.5), 0.02),
      );
      await tester.pump(ms(50));
      await tester.pump();
      expect(find.byType(PrintingTile), findsWidgets);
    });

    testWidgets('AC-10: a second tap during the fold restarts from the '
        'shown height', (tester) async {
      await _pump(tester, phone: true);
      final h0 = _height(tester, _applied);
      await _toggle(tester, _applied, phone: true);
      await tester.pump(ms(150));
      final shown = _height(tester, _applied);
      expect(shown, lessThan(h0));
      await _toggle(tester, _applied, phone: true);
      expect(_toggles, 2);
      await tester.pump(ms(20));
      expect(_height(tester, _applied), greaterThan(shown));
      await tester.pump(ms(300));
      await tester.pump();
      expect(_height(tester, _applied), h0);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): height and chevron at once, '
          'contents fade in 100 ms', (tester) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await _pump(tester, phone: true);
        final h0 = _height(tester, _applied);
        await _toggle(tester, _applied, phone: true);
        expect(_height(tester, _applied), 0);
        expect(
          _angle(tester, MobileKeys.sheetCategoryChevron(_applied)),
          closeTo(-math.pi / 2, 0.01),
        );
        await tester.pump(ms(100));
        await tester.pump();
        expect(
          find.byKey(MobileKeys.sheetCategoryBody(_applied)),
          findsNothing,
        );

        await _toggle(tester, _applied, phone: true);
        expect(_height(tester, _applied), h0);
        expect(_angle(tester, MobileKeys.sheetCategoryChevron(_applied)), 0);
        await tester.pump(ms(50));
        expect(
          _opacity(tester, MobileKeys.sheetCategoryTiles(_applied)),
          closeTo(_curve(0.5), 0.02),
        );
        await tester.pump(ms(50));
        await tester.pump();
        expect(_opacity(tester, MobileKeys.sheetCategoryTiles(_applied)), 1);
      });
    }
  });
}
