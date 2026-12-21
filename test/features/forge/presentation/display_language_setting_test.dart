import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';
import '../../../support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _state = ForgeState(
  settings: ForgeSettings(outputDir: '~/Documents/proxyforge'),
  engine: readyEngine,
  cache: CacheStats(path: '/c', bytes: 312000000, imageCount: 412),
  settingsOpen: true,
  input: PastedDecklist('1 Sol Ring (C21) 263'),
);

Future<_MockCubit> _mount(
  WidgetTester tester, {
  required Size size,
  required bool phone,
  required bool web,
  DisplayLanguage language = DisplayLanguage.fr,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: _state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: AppStringsScope(
        strings: AppStrings.forLanguage(language),
        child: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: phone
              ? MobileForgePage(
                  thumbnailImage: fakeThumbnail,
                  isWeb: web,
                  onHome: () {},
                )
              : ForgePage(thumbnailImage: fakeThumbnail, isWeb: web),
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Future<void> _openGeneralTab(WidgetTester tester) async {
  await tester.tap(find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language)));
  await tester.pump();
}

Future<void> _scrollToBottom(WidgetTester tester) async {
  await tester.drag(
    find.byType(SingleChildScrollView).last,
    const Offset(0, -3000),
  );
  await tester.pump();
}

void main() {
  setUpAll(() => registerFallbackValue(DisplayLanguage.en));

  group('FT-130 AC-3 desktop and wide web', () {
    for (final (web, next) in [
      (false, 'Dossier de sortie'),
      (true, 'Images'),
    ]) {
      final where = web ? 'Ce navigateur' : 'Installation';
      testWidgets('first row of the $where tab, then the existing blocks', (
        tester,
      ) async {
        final cubit = await _mount(
          tester,
          size: const Size(1280, 720),
          phone: false,
          web: web,
        );
        await _openGeneralTab(tester);

        final row = find.byKey(ForgeKeys.displayLanguageRow);
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text('Langue de l’app')),
          findsOneWidget,
        );
        // FT-132 : « Français » est aussi le résumé de la ligne du groupe.
        expect(find.text('Français'), findsNWidgets(2));
        expect(find.text('English'), findsOneWidget);
        // FT-132 : le groupe « Langue de l’app » ne porte que la ligne.
        expect(find.text(next), findsNothing);

        await tester.tap(find.byKey(ForgeKeys.segment(DisplayLanguage.en)));
        await tester.pump();
        verify(() => cubit.setDisplayLanguage(DisplayLanguage.en)).called(1);
      });

      testWidgets('$where tab in English: same row, English copy', (
        tester,
      ) async {
        final cubit = await _mount(
          tester,
          size: const Size(1280, 720),
          phone: false,
          web: web,
          language: DisplayLanguage.en,
        );
        await _openGeneralTab(tester);

        // Le titre du panneau ; sur le web, la barre dit aussi « Settings »
        // depuis L1, et l'onglet Ce navigateur a son bloc « Settings »
        // (« Réglages » en français) depuis L3.
        expect(
          find.descendant(
            of: find.byType(SettingsPanel),
            matching: find.text('Settings'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(ForgeKeys.displayLanguageRow),
            matching: find.text('App language'),
          ),
          findsOneWidget,
        );
        // Les options gardent leur nom dans leur langue ; « English » est
        // aussi le résumé de la ligne du groupe, et sur le web celui de
        // « Cartes » (langue des cartes, sans pourcentage d'upscale) (FT-132).
        expect(find.text('Français'), findsOneWidget);
        expect(find.text('English'), findsNWidgets(web ? 3 : 2));

        await tester.tap(find.byKey(ForgeKeys.segment(DisplayLanguage.fr)));
        await tester.pump();
        verify(() => cubit.setDisplayLanguage(DisplayLanguage.fr)).called(1);
      });
    }

    testWidgets('the other tabs have no language row', (tester) async {
      await _mount(
        tester,
        size: const Size(1280, 720),
        phone: false,
        web: false,
      );
      expect(find.byKey(ForgeKeys.displayLanguageRow), findsNothing);
    });
  });

  group('FT-130 AC-4 phone and narrow web', () {
    for (final web in [false, true]) {
      final where = web ? 'narrow web' : 'phone';
      // FT-132 (R2) : groupe « Langue de l’app » sous « Application », en
      // dernière famille ; son détail porte le segmenté des deux langues.
      testWidgets('$where: « Application » family, detail with two '
          'choices', (tester) async {
        final cubit = await _mount(
          tester,
          size: const Size(390, 844),
          phone: true,
          web: web,
        );
        await _scrollToBottom(tester);

        final row = find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language));
        expect(row, findsOneWidget);
        expect(find.text('Application'), findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text('Langue de l’app')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('Français')),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.text('Application')).dy,
          greaterThan(
            tester
                .getTopLeft(
                  find.byKey(ForgeKeys.settingsGroup(SettingsGroup.color)),
                )
                .dy,
          ),
        );

        await tester.tap(row);
        await tester.pumpAndSettle();
        final en = find.byKey(ForgeKeys.segment(DisplayLanguage.en));
        expect(en, findsOneWidget);
        expect(
          find.byKey(ForgeKeys.segment(DisplayLanguage.fr)),
          findsOneWidget,
        );

        await tester.tap(en);
        await tester.pumpAndSettle();
        verify(() => cubit.setDisplayLanguage(DisplayLanguage.en)).called(1);
      });

      testWidgets('$where in English', (tester) async {
        await _mount(
          tester,
          size: const Size(390, 844),
          phone: true,
          web: web,
          language: DisplayLanguage.en,
        );
        expect(find.text('Settings'), findsOneWidget);
        await _scrollToBottom(tester);
        final row = find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language));
        expect(find.text('App'), findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text('App language')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('English')),
          findsOneWidget,
        );
      });
    }
  });

  group('FT-130 AC-14 the setting fits in English', () {
    // Les vraies polices de l'app : la police d'essai par défaut dessine
    // chaque lettre en carré et ferait déborder des textes qui tiennent.
    setUpAll(loadBundledFonts);

    for (final size in const [Size(360, 780), Size(390, 844)]) {
      testWidgets('phone ${size.width.toInt()}: row and sheet, no overflow', (
        tester,
      ) async {
        await _mount(
          tester,
          size: size,
          phone: true,
          web: false,
          language: DisplayLanguage.en,
        );
        await _scrollToBottom(tester);
        await tester.tap(
          find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    for (final web in [false, true]) {
      testWidgets('desktop 1280 × 720 (web: $web): no overflow, segment '
          'labels whole', (tester) async {
        await _mount(
          tester,
          size: const Size(1280, 720),
          phone: false,
          web: web,
          language: DisplayLanguage.en,
        );
        await _openGeneralTab(tester);
        expect(tester.takeException(), isNull);
        for (final l in DisplayLanguage.values) {
          final text = tester.widget<Text>(
            find.descendant(
              of: find.byKey(ForgeKeys.segment(l)),
              matching: find.text(l.nativeName),
            ),
          );
          final painter = TextPainter(
            text: TextSpan(text: text.data, style: text.style),
            textDirection: TextDirection.ltr,
          )..layout();
          final box = tester.getSize(
            find.descendant(
              of: find.byKey(ForgeKeys.segment(l)),
              matching: find.text(l.nativeName),
            ),
          );
          expect(box.width, greaterThanOrEqualTo(painter.width - .5));
        }
      });
    }
  });
}
