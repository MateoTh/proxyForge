import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';

import '../../../../support/forge_fakes.dart';

void main() {
  group('FT-129 AC-3/AC-4 ForgeCubit.setDisplayLanguage', () {
    test('stores the choice in the settings and saves it', () async {
      final h = ForgeHarness();
      final cubit = h.build();
      addTearDown(cubit.close);

      cubit.setDisplayLanguage(DisplayLanguage.en);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.settings.displayLanguage, DisplayLanguage.en);
      expect(h.settings.saved?.displayLanguage, DisplayLanguage.en);
    });

    test('choosing the current language again writes nothing', () async {
      final h = ForgeHarness();
      final cubit = h.build();
      addTearDown(cubit.close);
      cubit.setDisplayLanguage(DisplayLanguage.fr);
      await Future<void>.delayed(Duration.zero);
      final writes = h.settings.writes.length;

      cubit.setDisplayLanguage(DisplayLanguage.fr);
      await Future<void>.delayed(Duration.zero);

      expect(h.settings.writes.length, writes);
    });

    test('changing the language keeps the rest of the state', () async {
      final cubit = ForgeHarness().build();
      addTearDown(cubit.close);
      cubit.openSettings();
      final before = cubit.state;

      cubit.setDisplayLanguage(DisplayLanguage.en);

      expect(cubit.state.settingsOpen, isTrue);
      expect(cubit.state.input, before.input);
      expect(cubit.state.phase, before.phase);
    });
  });
}
