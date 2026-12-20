import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';

void main() {
  group('FT-129 AC-1 resolveDisplayLanguage', () {
    test('French system → fr (the region is dropped by the caller)', () {
      expect(resolveDisplayLanguage(['fr']), DisplayLanguage.fr);
    });

    test('English system → en', () {
      expect(resolveDisplayLanguage(['en']), DisplayLanguage.en);
    });

    test('the first known language wins', () {
      expect(resolveDisplayLanguage(['de', 'en', 'fr']), DisplayLanguage.en);
      expect(resolveDisplayLanguage(['de', 'fr', 'en']), DisplayLanguage.fr);
    });

    test('unknown or no language → en (fallback)', () {
      expect(resolveDisplayLanguage(['ja']), DisplayLanguage.en);
      expect(resolveDisplayLanguage(['de', 'it']), DisplayLanguage.en);
      expect(resolveDisplayLanguage(const []), DisplayLanguage.en);
    });

    test('language codes are matched case-insensitively', () {
      expect(resolveDisplayLanguage(['FR']), DisplayLanguage.fr);
    });
  });

  group('FT-129 DisplayLanguage', () {
    test('each language is named in its own language', () {
      expect(DisplayLanguage.fr.nativeName, 'Français');
      expect(DisplayLanguage.en.nativeName, 'English');
    });

    test('codes round-trip; unknown codes give null', () {
      for (final l in DisplayLanguage.values) {
        expect(DisplayLanguage.fromCode(l.code), l);
      }
      expect(DisplayLanguage.fromCode('de'), isNull);
      expect(DisplayLanguage.fromCode(null), isNull);
    });
  });
}
