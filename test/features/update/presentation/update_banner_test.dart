import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_icons.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';
import 'package:proxyforge/features/forge/presentation/widgets/inline_notice.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/update/presentation/restart_block.dart';
import 'package:proxyforge/features/update/presentation/update_banner.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_keys.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';

/// FT-115 AC-5, AC-6, AC-7 : bandeau au-dessus de la page.
/// FT-135 AC-6, AC-9 : états E1 à E6 (contrat UI de la spec).
class _MockUpdateCubit extends MockCubit<UpdateState> implements UpdateCubit {}

void main() {
  late _MockUpdateCubit cubit;
  const page = Key('page');

  setUp(() {
    cubit = _MockUpdateCubit();
    when(() => cubit.download()).thenAnswer((_) async {});
    when(() => cubit.dismiss()).thenAnswer((_) async {});
    when(() => cubit.update()).thenAnswer((_) async {});
    when(() => cubit.restart()).thenAnswer((_) async {});
    when(() => cubit.acknowledge()).thenAnswer((_) async {});
    when(() => cubit.cancel()).thenReturn(null);
  });

  Future<void> pumpState(
    WidgetTester tester,
    UpdateState state, {
    RestartBlock block = RestartBlock.none,
    Size size = const Size(1280, 800),
    Brightness brightness = Brightness.light,
  }) async {
    when(() => cubit.state).thenReturn(state);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(brightness),
        home: BlocProvider<UpdateCubit>.value(
          value: cubit,
          child: UpdateBanner(
            blockOf: (_) => block,
            child: const Scaffold(body: SizedBox.expand(key: page)),
          ),
        ),
      ),
    );
  }

  Future<void> pump(WidgetTester tester, AppVersion? version) => pumpState(
    tester,
    version == null ? const UpdateIdle() : UpdateAvailable(version),
  );

  testWidgets('AC-5 - bandeau affiché avec la version et Télécharger', (
    tester,
  ) async {
    await pump(tester, const AppVersion(0, 1, 3));
    expect(find.byKey(UpdateKeys.banner), findsOneWidget);
    expect(find.text('proxyforge 0.1.3 est disponible'), findsOneWidget);
    expect(find.text('Télécharger'), findsOneWidget);
    final notice = tester.widget<InlineNotice>(find.byKey(UpdateKeys.notice));
    expect(notice.color, ForgeColors.light.wa);
  });

  testWidgets('AC-5 - contrat : 40 de haut, toute la largeur, page dessous', (
    tester,
  ) async {
    await pump(tester, const AppVersion(0, 1, 3));
    final banner = tester.getRect(find.byKey(UpdateKeys.banner));
    expect(banner, const Rect.fromLTWH(0, 0, 1280, 40));
    expect(
      tester.getRect(find.byKey(page)),
      const Rect.fromLTWH(0, 40, 1280, 760),
    );
  });

  for (final (platform, left) in const [
    (TargetPlatform.windows, 24.0),
    (TargetPlatform.macOS, 80.0),
  ]) {
    testWidgets('AC-5 - $platform : le message commence à $left '
        '(macOS : place des pastilles de la fenêtre)', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pump(tester, const AppVersion(0, 1, 3));
      final notice = tester.getRect(find.byKey(UpdateKeys.notice));
      expect(notice.left, left);
      expect(tester.getRect(find.byKey(UpdateKeys.dismiss)).right, 1280 - 24);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  test('marge macOS = celle de la barre de la page (FT-107)', () {
    expect(UpdateBanner.macPadLeft, WebAppBar.macPadLeft);
  });

  testWidgets('AC-5 - pas de bandeau ni d’espace réservé', (tester) async {
    await pump(tester, null);
    expect(find.byKey(UpdateKeys.banner), findsNothing);
    expect(
      tester.getRect(find.byKey(page)),
      const Rect.fromLTWH(0, 0, 1280, 800),
    );
  });

  testWidgets('AC-6 - Télécharger appelle download, le bandeau reste', (
    tester,
  ) async {
    await pump(tester, const AppVersion(0, 1, 3));
    await tester.tap(find.text('Télécharger'));
    verify(() => cubit.download()).called(1);
    verifyNever(() => cubit.dismiss());
  });

  testWidgets('AC-7 - la croix appelle dismiss', (tester) async {
    await pump(tester, const AppVersion(0, 1, 3));
    final dismiss = find.byKey(UpdateKeys.dismiss);
    expect(tester.getSize(dismiss), const Size(32, 32));
    expect(
      find.descendant(of: dismiss, matching: find.byIcon(ForgeIcons.x)),
      findsOneWidget,
    );
    expect(find.byTooltip('Ignorer cette version'), findsOneWidget);
    await tester.tap(dismiss);
    verify(() => cubit.dismiss()).called(1);
    verifyNever(() => cubit.download());
  });

  testWidgets('fenêtre étroite : rien ne déborde', (tester) async {
    when(() => cubit.state)
        .thenReturn(const UpdateAvailable(AppVersion(10, 20, 30)));
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: BlocProvider<UpdateCubit>.value(
          value: cubit,
          child: const UpdateBanner(child: SizedBox.expand(key: page)),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(UpdateKeys.dismiss), findsOneWidget);
  });

  // --- FT-135 ---------------------------------------------------------------

  const v = AppVersion(0, 1, 3);

  Color iconColor(WidgetTester tester) => tester
      .widget<Icon>(
        find.descendant(
          of: find.byKey(UpdateKeys.notice),
          matching: find.byType(Icon),
        ),
      )
      .color!;

  Future<void> expectContract(WidgetTester tester) async {
    expect(
      tester.getRect(find.byKey(UpdateKeys.banner)),
      const Rect.fromLTWH(0, 0, 1280, 40),
    );
    // Ligne de 20 centrée dans les 39 au-dessus du filet, à 24 du bord.
    final line = tester.getRect(find.byKey(UpdateKeys.notice));
    expect(line.left, 24);
    expect(line.center.dy, closeTo(19.5, 0.01));
    expect(
      tester.getRect(find.byKey(page)),
      const Rect.fromLTWH(0, 40, 1280, 760),
    );
  }

  testWidgets('AC-9 - E1 installée : « Mettre à jour » lance la mise à jour, '
      'croix « Ignorer cette version »', (tester) async {
    await pumpState(tester, const UpdateAvailable(v, automatic: true));
    await expectContract(tester);
    expect(find.text('proxyforge 0.1.3 est disponible'), findsOneWidget);
    expect(find.text('Télécharger'), findsNothing);
    final notice = tester.widget<InlineNotice>(find.byKey(UpdateKeys.notice));
    expect(notice.color, ForgeColors.light.wa);
    await tester.tap(find.text('Mettre à jour'));
    verify(() => cubit.update()).called(1);
    verifyNever(() => cubit.download());
    expect(find.byTooltip('Ignorer cette version'), findsOneWidget);
    await tester.tap(find.byKey(UpdateKeys.dismiss));
    verify(() => cubit.dismiss()).called(1);
  });

  testWidgets('AC-9 - E2 téléchargement : texte, pourcentage, barre de 3 en '
      'bas, Annuler, pas de croix', (tester) async {
    await pumpState(tester, const UpdateDownloading(v, 42));
    await expectContract(tester);
    expect(
      find.text('Téléchargement de proxyforge 0.1.3… 42 %'),
      findsOneWidget,
    );
    expect(iconColor(tester), ForgeColors.light.fg2);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(UpdateKeys.progress),
    );
    expect(bar.value, closeTo(0.42, 1e-9));
    expect(bar.color, ForgeColors.light.pr);
    final rect = tester.getRect(find.byKey(UpdateKeys.progress));
    expect(rect, const Rect.fromLTWH(0, 37, 1280, 3));
    expect(find.byKey(UpdateKeys.dismiss), findsNothing);
    await tester.tap(find.text('Annuler'));
    verify(() => cubit.cancel()).called(1);
  });

  testWidgets('AC-9 - E3 prêt : « Redémarrer », icône ok, pas de croix', (
    tester,
  ) async {
    await pumpState(tester, const UpdateReady(v));
    await expectContract(tester);
    expect(find.text('proxyforge 0.1.3 est prêt'), findsOneWidget);
    expect(iconColor(tester), ForgeColors.light.ok);
    expect(find.byKey(UpdateKeys.dismiss), findsNothing);
    expect(find.byKey(UpdateKeys.blocked), findsNothing);
    await tester.tap(find.text('Redémarrer'));
    verify(() => cubit.restart()).called(1);
  });

  for (final (block, reason) in const [
    (RestartBlock.forge, 'Redémarrage possible à la fin de la forge'),
    (RestartBlock.preview, 'Exporte ou termine ton deck pour redémarrer'),
  ]) {
    testWidgets('AC-6 - E3 bloqué ($block) : raison en fg3, pas de '
        '« Redémarrer »', (tester) async {
      await pumpState(tester, const UpdateReady(v), block: block);
      expect(find.text('Redémarrer'), findsNothing);
      final text = tester.widget<Text>(find.byKey(UpdateKeys.blocked));
      expect(text.data, reason);
      expect(text.style?.color, ForgeColors.light.fg3);
      expect(text.style?.decoration, isNot(TextDecoration.underline));
      await tester.tap(find.byKey(UpdateKeys.blocked));
      verifyNever(() => cubit.restart());
    });
  }

  testWidgets('AC-6 - par défaut, le blocage suit la phase de la forge', (
    tester,
  ) async {
    final forge = _MockForgeCubit();
    when(() => forge.state).thenReturn(
      const ForgeState(
        settings: ForgeSettings(outputDir: '/out'),
        phase: ForgePhase.running,
      ),
    );
    when(() => cubit.state).thenReturn(const UpdateReady(v));
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ForgeCubit>.value(value: forge),
            BlocProvider<UpdateCubit>.value(value: cubit),
          ],
          child: const UpdateBanner(child: SizedBox.expand(key: page)),
        ),
      ),
    );
    expect(
      find.text('Redémarrage possible à la fin de la forge'),
      findsOneWidget,
    );
  });

  testWidgets('AC-9 - E4 échec : Réessayer, lien manuel, croix « Masquer »', (
    tester,
  ) async {
    await pumpState(tester, const UpdateFailed(v));
    await expectContract(tester);
    expect(find.text('La mise à jour n’a pas abouti'), findsOneWidget);
    expect(iconColor(tester), ForgeColors.light.er);
    await tester.tap(find.text('Réessayer'));
    verify(() => cubit.update()).called(1);
    await tester.tap(find.text('Télécharger l’installeur'));
    verify(() => cubit.download()).called(1);
    expect(find.byTooltip('Masquer'), findsOneWidget);
    await tester.tap(find.byKey(UpdateKeys.dismiss));
    verify(() => cubit.acknowledge()).called(1);
    verifyNever(() => cubit.dismiss());
  });

  testWidgets('AC-9 - E4 sans réessai : lien manuel seul', (tester) async {
    await pumpState(tester, const UpdateFailed(v, canRetry: false));
    expect(find.text('Réessayer'), findsNothing);
    expect(find.text('Télécharger l’installeur'), findsOneWidget);
  });

  testWidgets('AC-9 - E5 échec constaté au lancement : version citée', (
    tester,
  ) async {
    await pumpState(tester, const UpdateFailed(v, atLaunch: true));
    expect(
      find.text('La mise à jour vers 0.1.3 n’a pas abouti'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.byTooltip('Masquer'), findsOneWidget);
  });

  testWidgets('AC-9 - E6 à jour : aucun lien, croix « Masquer »', (
    tester,
  ) async {
    await pumpState(tester, const UpdateDone(v));
    await expectContract(tester);
    expect(find.text('proxyforge est à jour (0.1.3)'), findsOneWidget);
    expect(iconColor(tester), ForgeColors.light.ok);
    await tester.tap(find.byKey(UpdateKeys.dismiss));
    verify(() => cubit.acknowledge()).called(1);
  });

  for (final state in const <UpdateState>[
    UpdateAvailable(AppVersion(10, 20, 30), automatic: true),
    UpdateDownloading(AppVersion(10, 20, 30), 100),
    UpdateReady(AppVersion(10, 20, 30)),
    UpdateFailed(AppVersion(10, 20, 30), atLaunch: true),
    UpdateDone(AppVersion(10, 20, 30)),
  ]) {
    for (final width in [800.0, 400.0]) {
      testWidgets('AC-9 - $state à $width, sombre : rien ne déborde', (
        tester,
      ) async {
        await pumpState(
          tester,
          state,
          size: Size(width, 600),
          brightness: Brightness.dark,
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byKey(UpdateKeys.banner)).height, 40);
      });
    }
  }

  testWidgets('AC-9 - E3 bloqué à 400 : rien ne déborde', (tester) async {
    await pumpState(
      tester,
      const UpdateReady(AppVersion(10, 20, 30)),
      block: RestartBlock.preview,
      size: const Size(400, 600),
    );
    expect(tester.takeException(), isNull);
  });
}

class _MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}
