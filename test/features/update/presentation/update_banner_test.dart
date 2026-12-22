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
import 'package:proxyforge/features/update/presentation/update_banner.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_keys.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';

/// FT-115 AC-5, AC-6, AC-7 : bandeau au-dessus de la page.
/// FT-135 : en attendant la maquette, seul « disponible » fait le bandeau,
/// au rendu FT-115.
class _MockUpdateCubit extends MockCubit<UpdateState> implements UpdateCubit {}

void main() {
  late _MockUpdateCubit cubit;
  const page = Key('page');

  setUp(() {
    cubit = _MockUpdateCubit();
    when(() => cubit.download()).thenAnswer((_) async {});
    when(() => cubit.dismiss()).thenAnswer((_) async {});
  });

  Future<void> pumpState(WidgetTester tester, UpdateState state) async {
    when(() => cubit.state).thenReturn(state);
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<UpdateCubit>.value(
          value: cubit,
          child: const UpdateBanner(
            child: Scaffold(body: SizedBox.expand(key: page)),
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

  testWidgets('FT-135 - installée : même rendu FT-115 en attendant la '
      'maquette', (tester) async {
    await pumpState(
      tester,
      const UpdateAvailable(AppVersion(0, 1, 3), automatic: true),
    );
    expect(find.text('proxyforge 0.1.3 est disponible'), findsOneWidget);
    await tester.tap(find.text('Télécharger'));
    verify(() => cubit.download()).called(1);
  });

  for (final state in const <UpdateState>[
    UpdateDownloading(AppVersion(0, 1, 3), 42),
    UpdateReady(AppVersion(0, 1, 3)),
    UpdateFailed(AppVersion(0, 1, 3)),
    UpdateFailed(AppVersion(0, 1, 3), atLaunch: true),
    UpdateDone(AppVersion(0, 1, 3)),
  ]) {
    testWidgets('FT-135 - $state : pas encore de bandeau (maquette '
        'attendue)', (tester) async {
      await pumpState(tester, state);
      expect(find.byKey(UpdateKeys.banner), findsNothing);
      expect(
        tester.getRect(find.byKey(page)),
        const Rect.fromLTWH(0, 0, 1280, 800),
      );
    });
  }
}
