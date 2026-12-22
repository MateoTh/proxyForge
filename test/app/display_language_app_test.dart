import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/l10n/app_strings.dart';

import '../support/forge_fakes.dart';

Future<ForgeCubit> _boot(
  WidgetTester tester, {
  List<Locale>? system,
  List<String>? documentLanguages,
  void Function(ForgeCubit)? before,
}) async {
  tester.view.physicalSize = const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (system != null) tester.platformDispatcher.localesTestValue = system;
  final cubit = ForgeHarness().build();
  addTearDown(cubit.close);
  before?.call(cubit);
  await tester.pumpWidget(
    ProxyforgeApp(cubit: cubit, documentLanguage: documentLanguages?.add),
  );
  await tester.pump();
  return cubit;
}

/// L'état du cubit arrive par un flux (asynchrone) : une image pour le
/// recevoir, une pour redessiner.
Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

String _shown(WidgetTester tester) =>
    AppStrings.of(tester.element(find.byType(ForgePage))).settingsTitle;

void main() {
  group('FT-130 AC-1 language shown at launch, without a choice', () {
    for (final (system, expected) in [
      (const [Locale('fr', 'FR')], 'Réglages'),
      (const [Locale('fr', 'CA')], 'Réglages'),
      (const [Locale('en', 'US')], 'Settings'),
      (const [Locale('en', 'GB')], 'Settings'),
      (const [Locale('de', 'DE'), Locale('fr', 'FR')], 'Réglages'),
      (const [Locale('ja', 'JP')], 'Settings'),
      (const [Locale('de', 'DE'), Locale('it', 'IT')], 'Settings'),
    ]) {
      testWidgets('system $system → $expected', (tester) async {
        await _boot(tester, system: system);
        expect(_shown(tester), expected);
      });
    }
  });

  testWidgets('FT-130 AC-2 a stored choice wins over the system', (
    tester,
  ) async {
    await _boot(
      tester,
      system: const [Locale('en', 'US')],
      before: (c) => c.setDisplayLanguage(DisplayLanguage.fr),
    );
    expect(_shown(tester), 'Réglages');
  });

  testWidgets('FT-130 R6 without a choice, the app follows a system change', (
    tester,
  ) async {
    await _boot(tester, system: const [Locale('fr', 'FR')]);
    expect(_shown(tester), 'Réglages');

    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    await tester.pump();

    expect(_shown(tester), 'Settings');
  });

  testWidgets('FT-130 R6 once chosen, a system change does not move it', (
    tester,
  ) async {
    await _boot(
      tester,
      system: const [Locale('fr', 'FR')],
      before: (c) => c.setDisplayLanguage(DisplayLanguage.fr),
    );
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    await tester.pump();
    expect(_shown(tester), 'Réglages');
  });

  testWidgets('FT-130 AC-5 switching from the Settings keeps the state, '
      'dialogs follow', (tester) async {
    final cubit = await _boot(tester);
    cubit.pasteText('1 Sol Ring (C21) 263');
    cubit.openSettings();
    await _frames(tester);
    await tester.tap(
      find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language)),
    );
    await tester.pump();
    expect(find.text('Réglages'), findsWidgets);

    await tester.tap(find.byKey(ForgeKeys.segment(DisplayLanguage.en)));
    await _frames(tester);

    expect(cubit.state.settings.displayLanguage, DisplayLanguage.en);
    expect(cubit.state.settingsOpen, isTrue);
    expect(cubit.state.input.text, '1 Sol Ring (C21) 263');
    expect(find.byKey(ForgeKeys.displayLanguageRow), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(ForgeKeys.displayLanguageRow),
        matching: find.text('App language'),
      ),
      findsOneWidget,
    );
    expect(_shown(tester), 'Settings');

    // Une route ouverte ensuite (dialogue) a aussi les textes anglais.
    showDialog<void>(
      context: tester.element(find.byType(ForgePage)),
      builder: (context) =>
          Text('dialog: ${AppStrings.of(context).settingsTitle}'),
    );
    await tester.pumpAndSettle();
    expect(find.text('dialog: Settings'), findsOneWidget);
  });

  testWidgets('FT-130 AC-5 the web page language follows (lang of <html>)', (
    tester,
  ) async {
    final langs = <String>[];
    final cubit = await _boot(
      tester,
      system: const [Locale('fr', 'FR')],
      documentLanguages: langs,
    );
    expect(langs.last, 'fr');

    cubit.setDisplayLanguage(DisplayLanguage.en);
    await _frames(tester);
    expect(langs.last, 'en');

    final count = langs.length;
    cubit.pasteText('1 Sol Ring (C21) 263');
    await _frames(tester);
    expect(langs.length, count, reason: 'written only when it changes');
  });
}
