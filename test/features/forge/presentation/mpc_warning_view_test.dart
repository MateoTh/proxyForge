import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_warnings_card.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/warnings_bar.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

/// FT-138 AC-21 : H2, là où le jeu n'a pas le catalogue (site, store).
const _fr =
    "3 arts MPC Autofill ne sont pas disponibles ici : l'impression de la "
    'carte est utilisée.';
const _en =
    "3 MPC Autofill arts aren't available here: the card's printing is used "
    'instead.';

Future<void> _pump(WidgetTester tester, AppStrings strings, Widget child) =>
    tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: AppStringsScope(
          strings: strings,
          child: Scaffold(body: child),
        ),
      ),
    );

void main() {
  test('It is one warning, on every screen', () {
    const w = ForgeWarnings(mpcUnavailable: 3);
    expect(w.count, 1);
    expect(w.isEmpty, isFalse);
    expect(w.withoutUpscale, w);
    expect(mobileWarnings(w), w);
    expect(w.copyWith(notFound: const []).mpcUnavailable, 3);
    expect(const ForgeWarnings().isEmpty, isTrue);
  });

  for (final (strings, text, summary) in [
    (const AppStringsFr() as AppStrings, _fr, '3 arts MPC Autofill'),
    (const AppStringsEn() as AppStrings, _en, '3 MPC Autofill arts'),
  ]) {
    testWidgets('Aperçu: $summary', (tester) async {
      await _pump(
        tester,
        strings,
        const WarningsBar(
          warnings: ForgeWarnings(
            unrecognized: [UnrecognizedLine(lineNumber: 1, raw: '???')],
            mpcUnavailable: 3,
          ),
        ),
      );
      expect(find.text('(2)'), findsOneWidget);
      expect(find.textContaining(', $summary'), findsOneWidget);
      await tester.tap(find.byType(WarningsBar));
      await tester.pump();
      expect(find.text(text), findsOneWidget);
    });

    testWidgets('Téléphone: $summary', (tester) async {
      await _pump(
        tester,
        strings,
        const MobileWarningsCard(warnings: ForgeWarnings(mpcUnavailable: 3)),
      );
      await tester.tap(find.byKey(MobileKeys.warningsRow));
      await tester.pump();
      expect(find.text(text), findsOneWidget);
    });
  }

  test('One art', () {
    expect(
      const AppStringsFr().mpcUnavailableHere(1),
      "1 art MPC Autofill n'est pas disponible ici : l'impression de la "
      'carte est utilisée.',
    );
    expect(
      const AppStringsEn().mpcUnavailableHere(1),
      "1 MPC Autofill art isn't available here: the card's printing is used "
      'instead.',
    );
  });
}
