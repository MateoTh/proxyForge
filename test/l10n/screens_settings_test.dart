import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';

import '../support/web_home_support.dart';
import 'copy_scan.dart';
import 'screen_harness.dart';
import 'settings_scenes.dart';

/// FT-130 L3 (AC-11, AC-14) : Réglages, mise à jour et jetons thermiques
/// rendus en français puis en anglais ; en anglais, aucun texte identique
/// au français hors noms neutres, aucun français restant, aucun débordement.
void main() {
  setUpAll(loadBundledFonts);

  group('FT-130 L3 (AC-11, AC-14) — every text changes with the language', () {
    for (final scene in l3Scenes()) {
      testWidgets(scene.name, (tester) async {
        final fr = await renderTexts(tester, scene, DisplayLanguage.fr);
        expect(tester.takeException(), isNull, reason: 'French render');
        final en = await renderTexts(tester, scene, DisplayLanguage.en);
        expect(tester.takeException(), isNull, reason: 'no overflow in en');
        final same = en.intersection(fr).where((s) => !languageNeutral(s));
        final french = en.where(
          (s) => !languageNeutral(s) && frenchLeft(s, showsFrench),
        );
        if (const bool.fromEnvironment('DUMP')) {
          for (final t in {...same, ...french}) {
            // ignore: avoid_print
            print('SAME\t${t.replaceAll('\n', '⏎')}');
          }
        }
        expect(same.toList()..sort(), isEmpty);
        expect(french.toList()..sort(), isEmpty, reason: 'French left in en');
      });
    }
  });
}
