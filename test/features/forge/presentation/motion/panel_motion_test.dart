import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/motion/panel_presence.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_fan.dart';

import '../../../../support/motion.dart';

/// FT-128 L1, AC-6 : MA2, le panneau du bas (desktop, 200 ms après le
/// contour de 50 ms) et la feuille du bas (téléphone, 250 ms), la grille qui
/// remonte en même temps.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _panel = SizedBox(
  key: Key('panel'),
  height: 300,
  child: ColoredBox(color: Color(0xFF223344)),
);

Future<void> _pump(
  WidgetTester tester, {
  required bool open,
  bool phone = false,
  VoidCallback? onScrim,
}) async {
  tester.view.physicalSize = phone
      ? const Size(390, 844)
      : const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final presence = PanelPresence(
    panel: open ? _panel : null,
    duration: phone ? ForgeMotion.sheet : ForgeMotion.panel,
    lead: ForgeMotion.panelOutlineLead,
    scrim: phone
        ? GestureDetector(
            key: const Key('scrim'),
            behavior: HitTestBehavior.opaque,
            onTap: onScrim,
            child: const ColoredBox(color: Color(0x80000000)),
          )
        : null,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      home: Scaffold(
        body: Stack(
          children: [
            if (phone)
              Positioned.fill(child: presence)
            else
              Positioned(left: 0, right: 0, bottom: 0, child: presence),
          ],
        ),
      ),
    ),
  );
}

double _dy(WidgetTester tester) => tester
    .widget<FractionalTranslation>(find.byKey(ForgeKeys.panelSlide))
    .translation
    .dy;

double _opacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.byKey(ForgeKeys.panelFade)).opacity;

bool _ignoring(WidgetTester tester) => tester
    .widgetList<IgnorePointer>(
      find.ancestor(
        of: find.byKey(const Key('panel')),
        matching: find.byType(IgnorePointer),
      ),
    )
    .any((w) => w.ignoring);

void main() {
  group('FT-128 AC-6 — MA2 panneau du bas', () {
    testWidgets('first display already open: no animation', (tester) async {
      await _pump(tester, open: true);
      expect(_dy(tester), 0);
      expect(_opacity(tester), 1);
    });

    testWidgets('opening: in the tree at once, waits 50 ms (outline), '
        'then rises in 200 ms', (tester) async {
      await _pump(tester, open: false);
      expect(find.byKey(const Key('panel')), findsNothing);
      await _pump(tester, open: true);
      expect(find.byKey(const Key('panel')), findsOneWidget);
      expect(_ignoring(tester), isFalse);
      await tester.pump();
      final values = await sampleAt(
        tester,
        at: [ms(50), ms(150), ms(250)],
        read: () => _dy(tester),
      );
      expect(values[0], closeTo(1, 0.001));
      expect(values[1], closeTo(1 - _curve(0.5), 0.02));
      expect(values[2], 0);
    });

    testWidgets('closing: frozen, no pointer, goes down in 200 ms, then '
        'leaves the tree', (tester) async {
      await _pump(tester, open: true);
      await _pump(tester, open: false);
      expect(find.byKey(const Key('panel')), findsOneWidget);
      expect(_ignoring(tester), isTrue);
      await tester.pump();
      await tester.pump(ms(100));
      expect(_dy(tester), closeTo(_curve(0.5), 0.02));
      await tester.pump(ms(100));
      await tester.pump();
      expect(find.byKey(const Key('panel')), findsNothing);
    });

    testWidgets('reopened while going down: rises again at once', (
      tester,
    ) async {
      await _pump(tester, open: true);
      await _pump(tester, open: false);
      await tester.pump();
      await tester.pump(ms(100));
      final down = _dy(tester);
      await _pump(tester, open: true);
      expect(_ignoring(tester), isFalse);
      await tester.pump();
      await tester.pump(ms(20));
      expect(_dy(tester), lessThan(down));
      await tester.pump(ms(250));
      expect(_dy(tester), 0);
    });

    testWidgets('phone: the sheet rises in 250 ms; the scrim does not move, '
        'and takes no tap once closing', (tester) async {
      var taps = 0;
      await _pump(tester, open: false, phone: true, onScrim: () => taps++);
      await _pump(tester, open: true, phone: true, onScrim: () => taps++);
      await tester.pump();
      await tester.pump(ms(50 + 125));
      expect(_dy(tester), closeTo(1 - _curve(0.5), 0.02));
      await tester.pump(ms(125));
      expect(_dy(tester), 0);
      await tester.tap(find.byKey(const Key('scrim')));
      expect(taps, 1);
      await _pump(tester, open: false, phone: true, onScrim: () => taps++);
      await tester.tap(find.byKey(const Key('scrim')), warnIfMissed: false);
      expect(taps, 1);
      await tester.pump();
      await tester.pump(ms(250));
      await tester.pump();
      expect(find.byKey(const Key('scrim')), findsNothing);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): fade of 100 ms, no slide', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await _pump(tester, open: false);
        await _pump(tester, open: true);
        await tester.pump();
        await tester.pump(ms(50));
        expect(_dy(tester), 0);
        expect(_opacity(tester), closeTo(_curve(0.5), 0.02));
        await tester.pump(ms(50));
        expect(_opacity(tester), 1);
        await _pump(tester, open: false);
        await tester.pump();
        await tester.pump(ms(100));
        await tester.pump();
        expect(find.byKey(const Key('panel')), findsNothing);
      });
    }
  });

  group('FT-128 AC-6 — MA2 la grille remonte avec le panneau', () {
    PreviewCard copy() => PreviewCard(
      key: const CardKey('blb-262'),
      originalKey: const CardKey('otj-272'),
      name: 'Plains',
      set: 'blb',
      number: '262',
      qty: 1,
      dfc: false,
      thumbnailUrl: Uri.parse('https://c/en/blb-262.jpg'),
      identity: 'OP',
    );

    Future<ScrollController> pumpGrid(
      WidgetTester tester,
      SyncThumbs thumbs, {
      int? openIndex,
      ScrollController? controller,
    }) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final scroll = controller ?? ScrollController();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.dark),
          home: Scaffold(
            body: SingleChildScrollView(
              controller: scroll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 600),
                  CardFan(
                    groupId: 'OP',
                    name: 'Plains',
                    copies: [copy(), copy(), copy()],
                    start: 0,
                    total: 3,
                    tileWidth: 136,
                    offset: 30,
                    thumbnailImage: thumbs.call,
                    legend: '',
                    openIndex: openIndex,
                    // Le haut du panneau : à 400 du haut de l'écran.
                    revealLimit: () => 400,
                  ),
                  const SizedBox(height: 800),
                ],
              ),
            ),
          ),
        ),
      );
      return scroll;
    }

    testWidgets('the grid scrolls from 50 to 250 ms, with the panel', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      final scroll = await pumpGrid(tester, thumbs);
      await pumpGrid(tester, thumbs, openIndex: 0, controller: scroll);
      await tester.pump();
      await tester.pump(ms(250));
      final target = scroll.offset;
      expect(target, greaterThan(0));
      // Rejouée depuis le haut pour lire les instants intermédiaires.
      scroll.jumpTo(0);
      await pumpGrid(tester, thumbs, controller: scroll);
      await pumpGrid(tester, thumbs, openIndex: 1, controller: scroll);
      await tester.pump();
      final values = await sampleAt(
        tester,
        at: [ms(50), ms(150), ms(250)],
        read: () => scroll.offset,
      );
      expect(values[0], closeTo(0, 0.5));
      expect(values[1], closeTo(target * _curve(0.5), 2));
      expect(values[2], closeTo(target, 0.5));
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): the grid jumps to its place', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        final thumbs = await SyncThumbs.create(tester);
        final scroll = await pumpGrid(tester, thumbs);
        await pumpGrid(tester, thumbs, openIndex: 0, controller: scroll);
        await tester.pump();
        final jumped = scroll.offset;
        expect(jumped, greaterThan(0));
        await tester.pump(ms(300));
        expect(scroll.offset, jumped);
      });
    }
  });
}
