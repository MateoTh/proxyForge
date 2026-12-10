import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/app/mobile_shell_page.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/screens/mobile_home_screen.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';

import '../support/forge_fakes.dart';
import '../support/images.dart';
import '../support/token_print_fakes.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(402, 874);

const _idle = ForgeState(
  settings: ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
    print: PrintSettings(paper: PaperSize.a4, backPreset: BackPreset.classic),
  ),
  engine: EngineUnavailable(),
  cache: sampleCache,
);

const _gb03 = TokenPrintPrefs(
  printer: SavedPrinter(id: 'a', name: 'GB03'),
);

/// FT-070 AC-3 / AC-4 : Accueil mobile, aller-retour vers la decklist et la
/// coquille Jetons thermiques, Réglages ouverts depuis l'Accueil.
void main() {
  late MockForgeCubit forge;
  late StreamController<ForgeState> forgeStates;

  setUp(() {
    forge = MockForgeCubit();
    forgeStates = StreamController<ForgeState>.broadcast();
    whenListen(forge, forgeStates.stream, initialState: _idle);
  });

  tearDown(() => forgeStates.close());

  Future<TokenPrintCubit> pump(
    WidgetTester tester, {
    TokenPrintPrefs prefs = const TokenPrintPrefs(),
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tokens = TokenPrintHarness(prefs: prefs).build();
    await tokens.start();
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(brightness),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ForgeCubit>.value(value: forge),
            BlocProvider<TokenPrintCubit>.value(value: tokens),
          ],
          child: const MobileShellPage(thumbnailImage: fakeThumbnail),
        ),
      ),
    );
    await tester.pump();
    return tokens;
  }

  group('FT-070 AC-3 — Accueil', () {
    testWidgets('AC-3 - copy and remembered printer', (tester) async {
      await pump(tester, prefs: _gb03);

      expect(find.text('proxyforge'), findsOneWidget);
      expect(find.text("Proxies d'un deck"), findsOneWidget);
      expect(find.text('Decklist → PDF à imprimer'), findsOneWidget);
      expect(find.text('Jetons thermiques'), findsOneWidget);
      expect(find.text('Mini imprimante Bluetooth'), findsOneWidget);
      // FT-101 (MB1) : une ligne mono dans l'entrée.
      expect(find.text('GB03 · dernière utilisée'), findsOneWidget);
      expect(find.text('Aucune imprimante associée'), findsNothing);
      expect(find.byType(MobileHomeScreen), findsNothing);
    });

    testWidgets('AC-3 - no printer associated', (tester) async {
      await pump(tester);

      expect(find.text('Aucune imprimante associée'), findsOneWidget);
      expect(find.textContaining('dernière utilisée'), findsNothing);
    });

    // FT-101 (MB1) : entrée sans pastille, imprimante dans l'entrée.
    testWidgets('AC-3 - entry geometry (FT-101 : printer inside the entry)', (
      tester,
    ) async {
      await pump(tester, prefs: _gb03);

      final deck = tester.getSize(find.byKey(TokenPrintKeys.deckEntry));
      expect(deck.height, greaterThanOrEqualTo(44));
      expect(deck.width, 402 - 32);
      final tokens = tester.getRect(find.byKey(TokenPrintKeys.tokensEntry));
      final status = tester.getRect(find.byKey(TokenPrintKeys.printerStatus));
      expect(tokens.contains(status.center), isTrue, reason: 'same entry');
      expect(
        tester.getTopLeft(find.byKey(TokenPrintKeys.tokensEntry)).dy -
            tester.getBottomLeft(find.byKey(TokenPrintKeys.deckEntry)).dy,
        closeTo(12, 1.5),
      );
    });

    testWidgets('AC-3 - pressed entry: hl background, bd border', (
      tester,
    ) async {
      await pump(tester, prefs: _gb03);
      final c = ForgeColors.light;
      BoxDecoration deco() =>
          tester
                  .widget<Ink>(
                    find.descendant(
                      of: find.byKey(TokenPrintKeys.deckEntry),
                      matching: find.byType(Ink),
                    ),
                  )
                  .decoration!
              as BoxDecoration;

      expect(deco().color, c.sf);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(TokenPrintKeys.deckEntry)),
      );
      await tester.pump();
      expect(deco().color, c.hl);
      expect((deco().border! as Border).top.color, c.bd);
      await gesture.cancel();
    });

    testWidgets('AC-3 - deck entry opens Repos', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
      await tester.pump();

      expect(find.byType(MobileHomeScreen), findsOneWidget);
    });

    testWidgets('AC-3 - tokens entry opens the tokens screen (FT-071)', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.byKey(TokenPrintKeys.tokensEntry));
      await tester.pump();

      expect(find.byKey(TokenPrintKeys.tokensScreen), findsOneWidget);
      // Le titre prend toute la place entre le chevron et l'engrenage.
      final title = tester.getRect(find.text('Jetons thermiques'));
      expect(title.width, greaterThan(200));
      expect(find.byKey(TokenPrintKeys.searchField), findsOneWidget);
      expect(find.text('Jetons thermiques'), findsOneWidget);
      expect(find.byKey(MobileKeys.homeBack), findsOneWidget);
    });

    testWidgets('FT-073 AC-1 - no gear on Accueil, each section has its own', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(MobileKeys.settingsButton), findsNothing);

      await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
      await tester.pump();
      expect(find.byKey(MobileKeys.settingsButton), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.settingsButton));
      verify(() => forge.openSettings()).called(1);

      await tester.tap(find.byKey(MobileKeys.homeBack));
      await tester.pump();
      await tester.tap(find.byKey(TokenPrintKeys.tokensEntry));
      await tester.pump();
      expect(find.byKey(MobileKeys.settingsButton), findsOneWidget);
    });
  });

  group('FT-070 AC-4 — retours', () {
    testWidgets('AC-4 - Repos bar: chevron + title, back to Accueil', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
      await tester.pump();

      expect(find.byKey(MobileKeys.homeBack), findsOneWidget);
      expect(find.text("Proxies d'un deck"), findsOneWidget);
      expect(find.text('proxyforge'), findsNothing);
      final back = tester.getRect(find.byKey(MobileKeys.homeBack));
      expect(back.size, const Size(44, 44));
      expect(back.left, 6);

      await tester.tap(find.byKey(MobileKeys.homeBack));
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.deckEntry), findsOneWidget);
    });

    testWidgets('AC-4 - system back from Repos returns to Accueil', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(find.byKey(TokenPrintKeys.deckEntry), findsOneWidget);
    });

    testWidgets('AC-4 - back from the tokens shell returns to Accueil', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(TokenPrintKeys.tokensEntry));
      await tester.pump();

      await tester.tap(find.byKey(MobileKeys.homeBack));
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.tokensEntry), findsOneWidget);

      await tester.tap(find.byKey(TokenPrintKeys.tokensEntry));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byKey(TokenPrintKeys.tokensEntry), findsOneWidget);
    });

    testWidgets('AC-4 - dark theme renders', (tester) async {
      await pump(tester, prefs: _gb03, brightness: Brightness.dark);

      expect(find.text('Jetons thermiques'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
