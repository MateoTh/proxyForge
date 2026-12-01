import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/gatherer_naming.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';

void main() {
  group('FT-082 AC-5 gathererSlug (slugs verified on 2026-12-01)', () {
    for (final (name, slug) in const [
      ('Sire of Seven Deaths', 'sire-of-seven-deaths'),
      ('Karn, Scion of Urza', 'karn-scion-of-urza'),
      ("Sazacap's Brew", 'sazacaps-brew'),
      ('Lórien Revealed', 'lórien-revealed'),
      ('Éowyn, Fearless Knight', 'éowyn-fearless-knight'),
      ('Kellan, the Kid', 'kellan-the-kid'),
      ('Bonecrusher Giant // Stomp', 'bonecrusher-giant'),
    ]) {
      test('$name → $slug', () => expect(gathererSlug(name), slug));
    }
  });

  group('FT-082 AC-5 gathererLocale', () {
    test('verified locales', () {
      expect(gathererLocale(CardLanguage.fr), 'fr-fr');
      expect(gathererLocale(CardLanguage.de), 'de-de');
      expect(gathererLocale(CardLanguage.es), 'es-es');
      expect(gathererLocale(CardLanguage.it), 'it-it');
      expect(gathererLocale(CardLanguage.ja), 'ja-jp');
    });

    test('English and unverified locales: none', () {
      for (final l in [
        CardLanguage.en,
        CardLanguage.pt,
        CardLanguage.ko,
        CardLanguage.ru,
        CardLanguage.zhs,
        CardLanguage.zht,
      ]) {
        expect(gathererLocale(l), isNull, reason: l.code);
      }
    });

    test('page address: upper-case set, accents percent-encoded', () {
      expect(
        gathererPage(
          set: 'ltr',
          number: '201',
          locale: 'fr-fr',
          name: 'Éowyn, Fearless Knight',
        ).toString(),
        'https://gatherer.wizards.com/LTR/fr-fr/201/%C3%A9owyn-fearless-knight',
      );
    });
  });
}
