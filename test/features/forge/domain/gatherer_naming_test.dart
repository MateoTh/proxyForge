import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/gatherer_naming.dart';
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
    test('every non-English language (verified on 2026-12-01)', () {
      expect(
        {
          for (final l in CardLanguage.values)
            if (l != CardLanguage.en) l: gathererLocale(l),
        },
        {
          CardLanguage.fr: 'fr-fr',
          CardLanguage.de: 'de-de',
          CardLanguage.it: 'it-it',
          CardLanguage.es: 'es-es',
          CardLanguage.pt: 'pt-br',
          CardLanguage.ja: 'ja-jp',
          CardLanguage.ko: 'ko-ko',
          CardLanguage.ru: 'ru-ru',
          CardLanguage.zhs: 'zh-cn',
          CardLanguage.zht: 'zh-tw',
        },
      );
    });

    test('English: none, Scryfall is kept', () {
      expect(gathererLocale(CardLanguage.en), isNull);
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
