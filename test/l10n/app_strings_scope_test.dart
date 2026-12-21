import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

/// Lit les textes et garde un compteur d'état : la bascule ne doit pas
/// le remettre à zéro (I4).
class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => taps++),
    child: Text('${AppStrings.of(context).settingsTitle} $taps'),
  );
}

void main() {
  group('FT-130 AppStringsScope', () {
    test('forLanguage gives each language its strings', () {
      expect(
        AppStrings.forLanguage(DisplayLanguage.fr).language,
        DisplayLanguage.fr,
      );
      expect(
        AppStrings.forLanguage(DisplayLanguage.en).language,
        DisplayLanguage.en,
      );
      expect(
        AppStrings.forLanguage(DisplayLanguage.fr).settingsTitle,
        'Réglages',
      );
      expect(
        AppStrings.forLanguage(DisplayLanguage.en).settingsTitle,
        'Settings',
      );
    });

    testWidgets('without a scope (bare MaterialApp in tests): French', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: _Probe()));
      expect(find.text('Réglages 0'), findsOneWidget);
    });

    testWidgets('a scope switch rebuilds dependents and keeps their state', (
      tester,
    ) async {
      Widget app(DisplayLanguage l) => MaterialApp(
        home: AppStringsScope(
          strings: AppStrings.forLanguage(l),
          child: const _Probe(),
        ),
      );
      await tester.pumpWidget(app(DisplayLanguage.fr));
      await tester.tap(find.byType(TextButton));
      await tester.pump();
      expect(find.text('Réglages 1'), findsOneWidget);

      await tester.pumpWidget(app(DisplayLanguage.en));

      expect(find.text('Settings 1'), findsOneWidget);
    });
  });
}
