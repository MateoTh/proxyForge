import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_fan.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printing_tile.dart';

import '../../../../support/motion.dart';

/// FT-128 L1 : MA1 (changement d'art en vague), MA4 (levée et contour d'un
/// exemplaire à l'autre), MA11 (survol d'une vignette de la bande d'arts).

PreviewCard _copy(String set, String number, {String lang = 'en'}) =>
    PreviewCard(
      key: CardKey('$set-$number'),
      originalKey: const CardKey('otj-272'),
      name: 'Plains',
      set: set,
      number: number,
      qty: 1,
      dfc: false,
      thumbnailUrl: Uri.parse('https://c/$lang/$set-$number.jpg'),
      identity: 'OP',
    );

List<PreviewCard> _all(int n, String set, String number) => [
  for (var i = 0; i < n; i++) _copy(set, number),
];

/// Écart de la vague entre deux exemplaires (plafond de 600 ms : le dernier
/// part au plus tard à 450 ms, son fondu dure 150 ms).
double _stepMs(int n) => n <= 1 ? 0 : math.min(60, 450 / (n - 1));

double _fade(WidgetTester tester, Key key) =>
    tester.widget<FadeTransition>(find.byKey(key)).opacity.value;

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

Future<void> _pumpFans(
  WidgetTester tester,
  SyncThumbs thumbs, {
  required List<List<PreviewCard>> segments,
  int? openIndex,
  Object? wave,
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final total = segments.fold(0, (n, s) => n + s.length);
  var start = 0;
  final fans = <Widget>[];
  for (final (i, s) in segments.indexed) {
    fans.add(
      CardFan(
        groupId: 'OP',
        name: 'Plains',
        copies: s,
        start: start,
        total: total,
        tileWidth: 60,
        offset: 20,
        thumbnailImage: thumbs.call,
        legend: '',
        badge: i == 0,
        caption: i == segments.length - 1,
        openIndex:
            openIndex != null &&
                openIndex >= start &&
                openIndex < start + s.length
            ? openIndex
            : null,
        flashToken: wave,
      ),
    );
    start += s.length;
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(brightness),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: fans,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('FT-128 AC-5 — MA1 changement d\'art', () {
    testWidgets('one copy: the old image fades into the new one in 150 ms', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      final before = _all(4, 'blb', '262');
      await _pumpFans(tester, thumbs, segments: [before], openIndex: 1);
      // Au premier affichage, rien ne se fond (pas d'animation d'ouverture).
      expect(find.byKey(ForgeKeys.copyArtPrevious('OP', 1)), findsNothing);
      expect(_fade(tester, ForgeKeys.copyArt('OP', 1)), 1);

      final after = [...before]..[1] = _copy('otj', '272');
      await _pumpFans(tester, thumbs, segments: [after], openIndex: 1);
      await tester.pump();
      // L'état final est là tout de suite : la nouvelle image est dans l'arbre.
      expect(find.byKey(ForgeKeys.copyArtPrevious('OP', 1)), findsOneWidget);
      final values = await sampleAt(
        tester,
        at: [ms(0), ms(75), ms(150)],
        read: () => _fade(tester, ForgeKeys.copyArt('OP', 1)),
      );
      expect(values[0], closeTo(0, 0.01));
      expect(values[1], closeTo(_curve(0.5), 0.02));
      expect(values[2], 1);
      await tester.pump();
      expect(find.byKey(ForgeKeys.copyArtPrevious('OP', 1)), findsNothing);
      // Les autres exemplaires ne bougent pas.
      expect(find.byKey(ForgeKeys.copyArtPrevious('OP', 0)), findsNothing);
    });

    for (final n in [4, 11]) {
      testWidgets('« Appliquer aux $n » : a wave from left to right, '
          '${_stepMs(n).toStringAsFixed(1)} ms apart, 600 ms at most', (
        tester,
      ) async {
        final thumbs = await SyncThumbs.create(tester);
        await _pumpFans(
          tester,
          thumbs,
          segments: [_all(n, 'blb', '262')],
          openIndex: 0,
        );
        final token = Object();
        await _pumpFans(
          tester,
          thumbs,
          segments: [_all(n, 'otj', '272')],
          openIndex: 0,
          wave: token,
        );
        await tester.pump();
        final step = _stepMs(n);
        // Au milieu du fondu du dernier exemplaire.
        final mid = (step * (n - 1) + 75).round();
        await tester.pump(ms(mid));
        for (var i = 0; i < n; i++) {
          final t = (mid - step * i) / 150;
          expect(
            _fade(tester, ForgeKeys.copyArt('OP', i)),
            closeTo(_curve(t), 0.03),
            reason: 'exemplaire $i à $mid ms',
          );
        }
        await tester.pump(ms(600 - mid));
        for (var i = 0; i < n; i++) {
          expect(_fade(tester, ForgeKeys.copyArt('OP', i)), 1);
        }
        await tester.pump();
        expect(
          find.byKey(ForgeKeys.copyArtPrevious('OP', n - 1)),
          findsNothing,
        );
      });
    }

    testWidgets('30 copies on two rows: the wave follows the copy order', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      await _pumpFans(
        tester,
        thumbs,
        segments: [_all(15, 'blb', '262'), _all(15, 'blb', '262')],
        openIndex: 0,
      );
      await _pumpFans(
        tester,
        thumbs,
        segments: [_all(15, 'otj', '272'), _all(15, 'otj', '272')],
        openIndex: 0,
        wave: Object(),
      );
      await tester.pump();
      final step = _stepMs(30);
      final startOf20 = step * 20;
      await tester.pump(ms((startOf20 - 5).round()));
      expect(_fade(tester, ForgeKeys.copyArt('OP', 20)), closeTo(0, 0.01));
      await tester.pump(ms(80));
      expect(_fade(tester, ForgeKeys.copyArt('OP', 20)), greaterThan(0.3));
      await tester.pump(ms(600));
      expect(_fade(tester, ForgeKeys.copyArt('OP', 29)), 1);
    });

    testWidgets('no outline any more after « Appliquer aux N » (pivot)', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      await _pumpFans(tester, thumbs, segments: [_all(4, 'blb', '262')]);
      await _pumpFans(
        tester,
        thumbs,
        segments: [_all(4, 'otj', '272')],
        wave: Object(),
      );
      await tester.pump();
      expect(find.byKey(ForgeKeys.copyFlash('OP')), findsNothing);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(ForgeKeys.copyOutline('OP', i)), findsNothing);
      }
      await tester.pump(ms(700));
    });

    testWidgets('language or recto / verso change: no fade (R5)', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      await _pumpFans(tester, thumbs, segments: [_all(2, 'blb', '262')]);
      await _pumpFans(
        tester,
        thumbs,
        segments: [
          [_copy('blb', '262', lang: 'fr'), _copy('blb', '262')],
        ],
      );
      await tester.pump();
      expect(find.byKey(ForgeKeys.copyArtPrevious('OP', 0)), findsNothing);
      expect(_fade(tester, ForgeKeys.copyArt('OP', 0)), 1);
    });

    testWidgets('the old image stays until the new one is decoded (R5)', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(
        tester,
        pending: {Uri.parse('https://c/en/otj-272.jpg')},
      );
      await _pumpFans(tester, thumbs, segments: [_all(1, 'blb', '262')]);
      await _pumpFans(tester, thumbs, segments: [_all(1, 'otj', '272')]);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(ForgeKeys.copyArtPrevious('OP', 0)), findsOneWidget);
      expect(_fade(tester, ForgeKeys.copyArt('OP', 0)), 0);
    });

    testWidgets('a second change during the fade is taken at once', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      await _pumpFans(tester, thumbs, segments: [_all(1, 'blb', '262')]);
      await _pumpFans(tester, thumbs, segments: [_all(1, 'otj', '272')]);
      await tester.pump();
      await tester.pump(ms(75));
      await _pumpFans(tester, thumbs, segments: [_all(1, 'dsk', '277')]);
      await tester.pump();
      final incoming = tester.widget<FadeTransition>(
        find.byKey(ForgeKeys.copyArt('OP', 0)),
      );
      final image = find.descendant(
        of: find.byWidget(incoming),
        matching: find.byType(Image),
      );
      expect(
        tester.widget<Image>(image).image,
        thumbs.call(Uri.parse('https://c/en/dsk-277.jpg')),
      );
      await tester.pump(ms(150));
      expect(_fade(tester, ForgeKeys.copyArt('OP', 0)), 1);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): all together, 100 ms', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        final thumbs = await SyncThumbs.create(tester);
        await _pumpFans(tester, thumbs, segments: [_all(11, 'blb', '262')]);
        await _pumpFans(
          tester,
          thumbs,
          segments: [_all(11, 'otj', '272')],
          wave: Object(),
        );
        await tester.pump();
        await tester.pump(ms(50));
        for (final i in [0, 5, 10]) {
          expect(
            _fade(tester, ForgeKeys.copyArt('OP', i)),
            closeTo(_curve(0.5), 0.03),
          );
        }
        await tester.pump(ms(50));
        expect(_fade(tester, ForgeKeys.copyArt('OP', 10)), 1);
      });
    }
  });

  group('FT-128 AC-8 — MA4 levée et contour', () {
    double top(WidgetTester tester, int i) =>
        tester.widget<Positioned>(find.byKey(ForgeKeys.copyTile('OP', i))).top!;
    double outline(WidgetTester tester, int i) {
      final f = find.byKey(ForgeKeys.copyOutline('OP', i));
      return f.evaluate().isEmpty ? 0 : tester.widget<Opacity>(f).opacity;
    }

    testWidgets('first display: the open copy is already up, outlined', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      await _pumpFans(
        tester,
        thumbs,
        segments: [_all(4, 'blb', '262')],
        openIndex: 2,
      );
      expect(top(tester, 2), -10);
      expect(outline(tester, 2), 1);
      expect(top(tester, 1), 0);
    });

    testWidgets('next copy: one goes down while the next goes up, 200 ms', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      final copies = _all(4, 'blb', '262');
      await _pumpFans(tester, thumbs, segments: [copies], openIndex: 1);
      await _pumpFans(tester, thumbs, segments: [copies], openIndex: 2);
      await tester.pump();
      await tester.pump(ms(100));
      final k = _curve(0.5);
      expect(top(tester, 1), closeTo(-10 * (1 - k), 0.3));
      expect(top(tester, 2), closeTo(-10 * k, 0.3));
      expect(outline(tester, 1), closeTo(1 - k, 0.03));
      expect(outline(tester, 2), closeTo(k, 0.03));
      await tester.pump(ms(100));
      expect(top(tester, 1), 0);
      expect(top(tester, 2), -10);
      await tester.pump();
      expect(find.byKey(ForgeKeys.copyOutline('OP', 1)), findsNothing);
    });

    testWidgets('opening a copy: the outline comes first, in 50 ms (MA2)', (
      tester,
    ) async {
      final thumbs = await SyncThumbs.create(tester);
      final copies = _all(4, 'blb', '262');
      await _pumpFans(tester, thumbs, segments: [copies]);
      await _pumpFans(tester, thumbs, segments: [copies], openIndex: 0);
      await tester.pump();
      await tester.pump(ms(50));
      expect(outline(tester, 0), 1);
      await tester.pump(ms(200));
      expect(top(tester, 0), -10);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): lift and outline jump', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        final thumbs = await SyncThumbs.create(tester);
        final copies = _all(4, 'blb', '262');
        await _pumpFans(tester, thumbs, segments: [copies], openIndex: 1);
        await _pumpFans(tester, thumbs, segments: [copies], openIndex: 2);
        await tester.pump();
        expect(top(tester, 2), -10);
        expect(top(tester, 1), 0);
        expect(outline(tester, 2), 1);
        expect(find.byKey(ForgeKeys.copyOutline('OP', 1)), findsNothing);
      });
    }
  });

  group('FT-128 AC-9 — MA11 survol d\'une vignette', () {
    ArtworkVariant variant() {
      final p = Printing(
        set: 'otj',
        setName: 'OTJ',
        number: '272',
        lang: 'en',
        name: 'Plains',
        printedName: null,
        artist: 'A',
        frameEffects: const [],
        releasedAt: DateTime(2024),
        paper: true,
        digital: false,
        thumbnailUrl: Uri.parse('https://c/en/otj-272.jpg'),
        layout: 'normal',
      );
      return ArtworkVariant(
        set: 'otj',
        number: '272',
        languages: {'en': p},
        isCurrent: false,
      );
    }

    const key = CardKey('otj-272');

    Future<void> pumpTile(
      WidgetTester tester, {
      Brightness brightness = Brightness.dark,
    }) async {
      final thumbs = await SyncThumbs.create(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(brightness),
          home: Scaffold(
            body: Center(
              child: PrintingTile(
                variant: variant(),
                thumbnailImage: thumbs.call,
                onTap: () {},
                applyAllLabel: 'Aux 4',
                onApplyAll: () {},
              ),
            ),
          ),
        ),
      );
    }

    double lift(WidgetTester tester) => tester
        .widget<Transform>(find.byKey(ForgeKeys.tileLift(key)))
        .transform
        .getTranslation()
        .y;

    Color shadow(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find.byKey(ForgeKeys.tileShadow(key)),
      );
      final shadows = (box.decoration as BoxDecoration).boxShadow ?? const [];
      return shadows.isEmpty ? const Color(0x00000000) : shadows.single.color;
    }

    Future<TestGesture> hover(WidgetTester tester) async {
      final g = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await g.addPointer(location: Offset.zero);
      addTearDown(g.removePointer);
      await g.moveTo(
        tester.getCenter(find.byKey(ForgeKeys.printingImage(key))),
      );
      return g;
    }

    testWidgets('mouse over: lift 3 px with a short shadow in 150 ms; '
        '« Aux N » fades in', (tester) async {
      await pumpTile(tester);
      expect(lift(tester), 0);
      await hover(tester);
      await tester.pump();
      await tester.pump(ms(75));
      expect(lift(tester), closeTo(-3 * _curve(0.5), 0.1));
      final aux = find.ancestor(
        of: find.byKey(ForgeKeys.applyAllOn(key)),
        matching: find.byType(FadeTransition),
      );
      expect(
        tester.widget<FadeTransition>(aux.first).opacity.value,
        closeTo(_curve(0.5), 0.03),
      );
      await tester.pump(ms(75));
      expect(lift(tester), -3);
      final box = tester.widget<DecoratedBox>(
        find.byKey(ForgeKeys.tileShadow(key)),
      );
      final s = (box.decoration as BoxDecoration).boxShadow!.single;
      expect(s.offset, const Offset(0, 8));
      expect(s.blurRadius, 16);
      expect(s.color, const Color.fromRGBO(0, 0, 0, .55));
    });

    testWidgets('light theme: lighter shadow rgba(20, 17, 13, .18)', (
      tester,
    ) async {
      await pumpTile(tester, brightness: Brightness.light);
      await hover(tester);
      await tester.pump();
      await tester.pump(ms(150));
      expect(shadow(tester), const Color.fromRGBO(20, 17, 13, .18));
    });

    testWidgets('touch: opacity 0.85 in 100 ms while pressed, back in 150 ms, '
        'no lift, no « Aux N »', (tester) async {
      await pumpTile(tester);
      final g = await tester.startGesture(
        tester.getCenter(find.byKey(ForgeKeys.printingImage(key))),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump();
      await tester.pump(ms(100));
      expect(
        tester.widget<Opacity>(find.byKey(ForgeKeys.tilePress(key))).opacity,
        closeTo(0.85, 0.001),
      );
      expect(lift(tester), 0);
      expect(find.byKey(ForgeKeys.applyAllOn(key)), findsNothing);
      await g.up();
      await tester.pump();
      await tester.pump(ms(150));
      expect(
        tester.widget<Opacity>(find.byKey(ForgeKeys.tilePress(key))).opacity,
        1,
      );
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): no lift, no shadow, '
          '« Aux N » in 100 ms', (tester) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await pumpTile(tester);
        await hover(tester);
        await tester.pump();
        await tester.pump(ms(50));
        final aux = find.ancestor(
          of: find.byKey(ForgeKeys.applyAllOn(key)),
          matching: find.byType(FadeTransition),
        );
        expect(
          tester.widget<FadeTransition>(aux.first).opacity.value,
          closeTo(_curve(0.5), 0.03),
        );
        await tester.pump(ms(100));
        expect(lift(tester), 0);
        expect(shadow(tester).a, 0);
      });
    }
  });
}
