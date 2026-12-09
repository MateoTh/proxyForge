import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/web_home.dart';
import 'package:proxyforge/app/web_layout_switch.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_page_renderer.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/screens/mobile_home_screen.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../support/forge_fakes.dart';
import '../support/web_fakes.dart';

/// FT-086 AC-1 : sur le web, l'accueil choisit les écrans mobiles sous
/// 720 px de large, la page desktop au-delà ; le choix suit le
/// redimensionnement et l'état vit dans le même `ForgeCubit`.
void main() {
  const narrowKey = Key('narrow');
  const wideKey = Key('wide');

  Future<void> setWidth(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pump();
  }

  Widget switchApp() => const MaterialApp(
    home: WebLayoutSwitch(
      wide: SizedBox(key: wideKey),
      narrow: SizedBox(key: narrowKey),
    ),
  );

  group('FT-086 AC-1 — WebLayoutSwitch', () {
    test('AC-1 - The breakpoint is 720 px', () {
      expect(webNarrowBreakpoint, 720);
    });

    testWidgets('AC-1 - A narrow viewport shows the mobile screens', (
      tester,
    ) async {
      await setWidth(tester, 400);
      await tester.pumpWidget(switchApp());

      expect(find.byKey(narrowKey), findsOneWidget);
      expect(find.byKey(wideKey), findsNothing);
    });

    testWidgets('AC-1 - A wide viewport shows the desktop page', (
      tester,
    ) async {
      await setWidth(tester, 1200);
      await tester.pumpWidget(switchApp());

      expect(find.byKey(wideKey), findsOneWidget);
      expect(find.byKey(narrowKey), findsNothing);
    });

    testWidgets('AC-1 - The breakpoint itself is wide', (tester) async {
      await setWidth(tester, 720);
      await tester.pumpWidget(switchApp());

      expect(find.byKey(wideKey), findsOneWidget);
      expect(find.byKey(narrowKey), findsNothing);
    });

    testWidgets('AC-1 - Just under the breakpoint is narrow', (tester) async {
      await setWidth(tester, 719);
      await tester.pumpWidget(switchApp());

      expect(find.byKey(narrowKey), findsOneWidget);
    });
  });

  group('FT-086 AC-1 — webHome', () {
    const deck = '1 Sol Ring (C21) 263';

    Future<ForgeCubit> pumpHome(WidgetTester tester) async {
      final files = await VirtualFiles.open(MemoryBlobs());
      final cubit = ForgeHarness().build();
      addTearDown(cubit.close);
      await cubit.start();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: webHome(files),
          ),
        ),
      );
      await tester.pump();
      return cubit;
    }

    String fieldText(WidgetTester tester, Key key) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(key),
            matching: find.byType(EditableText),
          ),
        )
        .controller
        .text;

    testWidgets('AC-1 - The web home mounts the mobile page when narrow', (
      tester,
    ) async {
      await setWidth(tester, 400);
      await pumpHome(tester);

      expect(find.byType(MobileForgePage), findsOneWidget);
      expect(find.byType(ForgePage), findsNothing);
      // AC-2 : pas d'Accueil sur le web.
      expect(find.byKey(MobileKeys.homeBack), findsNothing);
    });

    testWidgets(
      'AC-2 - The narrow page gets the web thumbnails, renderer and labels',
      (tester) async {
        await setWidth(tester, 400);
        final files = await VirtualFiles.open(MemoryBlobs());
        final png = Uint8List.fromList([1, 2, 3]);
        await files.write('/support/designs/a.png', png);
        final cubit = ForgeHarness().build();
        addTearDown(cubit.close);
        await cubit.start();
        await tester.pumpWidget(
          MaterialApp(
            theme: forgeTheme(Brightness.light),
            home: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: webHome(files),
            ),
          ),
        );
        await tester.pump();

        final page = tester.widget<MobileForgePage>(
          find.byType(MobileForgePage),
        );
        expect(page.isWeb, isTrue);
        expect(page.onHome, isNull);
        expect(page.pageRenderer, isA<WebPageRenderer>());
        final image = page.thumbnailImage(
          Uri.file('/support/designs/a.png', windows: false),
        );
        expect(image, isA<MemoryImage>());
        expect(
          (image as MemoryImage).bytes,
          same(files.read('/support/designs/a.png')),
        );
      },
    );

    testWidgets('AC-1 - The web home mounts the desktop page when wide', (
      tester,
    ) async {
      await setWidth(tester, 1200);
      await pumpHome(tester);

      expect(find.byType(ForgePage), findsOneWidget);
      expect(find.byType(MobileForgePage), findsNothing);
    });

    testWidgets(
      'AC-1 - Resizing swaps the interface and keeps the cubit state',
      (tester) async {
        // FT-089 : l'accueil web anime sa vitrine ; `pumpAndSettle` demande
        // des animations coupées (adaptation consignée au journal).
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await setWidth(tester, 400);
        final cubit = await pumpHome(tester);
        await tester.enterText(find.byKey(MobileKeys.decklistField), deck);
        await tester.pump();
        expect(cubit.state.input.text, deck);

        await setWidth(tester, 1200);
        await tester.pumpAndSettle();
        expect(find.byType(ForgePage), findsOneWidget);
        expect(fieldText(tester, ForgeKeys.decklistField), deck);

        await setWidth(tester, 400);
        await tester.pumpAndSettle();
        expect(find.byType(MobileForgePage), findsOneWidget);
        expect(fieldText(tester, MobileKeys.decklistField), deck);
        expect(cubit.state.input.text, deck);
      },
    );

    testWidgets('FT-089 AC-1 - The wide web home is the web page', (
      tester,
    ) async {
      await setWidth(tester, 1200);
      await pumpHome(tester);

      expect(tester.widget<ForgePage>(find.byType(ForgePage)).isWeb, isTrue);
    });

    testWidgets('FT-089 AC-7 - The narrow web home wires the thumbnails', (
      tester,
    ) async {
      await setWidth(tester, 400);
      await pumpHome(tester);

      final page = tester.widget<MobileForgePage>(find.byType(MobileForgePage));
      final screen = tester.widget<MobileHomeScreen>(
        find.byType(MobileHomeScreen),
      );
      expect(screen.isWeb, isTrue);
      expect(screen.thumbnailImage, same(page.thumbnailImage));
    });
  });
}
