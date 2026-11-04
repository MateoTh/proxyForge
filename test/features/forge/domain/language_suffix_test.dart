import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

const parser = DecklistParser();

void main() {
  group('FT-079 AC-1 CardLanguage', () {
    test('the eleven Scryfall languages, by code', () {
      expect(CardLanguage.values.map((l) => l.code), [
        'en',
        'fr',
        'de',
        'it',
        'es',
        'pt',
        'ja',
        'ko',
        'ru',
        'zhs',
        'zht',
      ]);
      expect(CardLanguage.fromCode('FR'), CardLanguage.fr);
      expect(CardLanguage.fromCode('ph'), isNull);
      expect(CardLanguage.fr.label, 'Français');
      expect(CardLanguage.fr.adjective, 'française');
      expect(CardLanguage.fr.inLabel, 'en français');
      expect(CardLanguage.zhs.label, 'Chinois simplifié');
      expect(CardLanguage.fr.tag, 'FR');
    });
  });

  group('FT-079 AC-1 suffixe de langue — parseur', () {
    test('a language suffix is captured among other tags', () {
      final e = parser.parseLine(
        '1 Kambal, Profiteering Mayor (OTJ) 211 [Land] [FR] *F*',
      )!;
      expect(e.name, 'Kambal, Profiteering Mayor');
      expect(e.lang, CardLanguage.fr);
      expect(e.key, const CardKey('otj-211'));
    });

    test('spacing, the last one wins, unknown codes are plain tags', () {
      expect(
        parser.parseLine('1 Bolt (2ED) 162 [ de ]')!.lang,
        CardLanguage.de,
      );
      expect(
        parser.parseLine('1 Bolt (2ED) 162 [fr] [en]')!.lang,
        CardLanguage.en,
      );
      expect(parser.parseLine('1 Bolt (2ED) 162 [xx]')!.lang, isNull);
      expect(parser.parseLine('1 Bolt (2ED) 162 [Land]')!.lang, isNull);
    });

    test('a language and a design live together', () {
      final e = parser.parseLine(
        '4 Lightning Bolt (2X2) 117 [fr] [perso: Bolt alter]',
      )!;
      expect(e.lang, CardLanguage.fr);
      expect(e.design, 'Bolt alter');
    });

    test('the token section and pair lines never carry a language', () {
      final r = parser.parse(
        '1 Kambal, Profiteering Mayor (OTJ) 211 [fr]\n'
        '1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [fr]\n'
        '// Jetons\n'
        '2 Treasure (TAFR) 15 [fr]\n',
      );
      expect(r.entries.map((e) => e.lang), [CardLanguage.fr, null, null]);
    });

    test('a localized entry is keyed by its language', () {
      final e = parser
          .parseLine('1 Kambal, Profiteering Mayor (OTJ) 211')!
          .withResolvedLanguage(CardLanguage.fr);
      expect(e.key, const CardKey('otj-211~fr'));
      expect(e.printKey, const CardKey('otj-211'));
      expect(
        parser
            .parseLine('1 Kambal, Profiteering Mayor (OTJ) 211')!
            .withResolvedLanguage(CardLanguage.en)
            .key,
        const CardKey('otj-211'),
      );
    });
  });

  group('FT-079 AC-1 suffixe de langue — réécriture', () {
    final plains = {const CardKey('otj-272')};

    test('a split by language writes [fr] on one group only', () {
      expect(
        rewriteCardLines(
          '11 Plains (OTJ) 272 [Land]\n',
          lineKeys: plains,
          groups: const [
            CardLine(qty: 5, set: 'otj', number: '272', lang: CardLanguage.en),
            CardLine(qty: 6, set: 'otj', number: '272', lang: CardLanguage.fr),
          ],
        ),
        '5 Plains (OTJ) 272 [Land] [en]\n6 Plains (OTJ) 272 [Land] [fr]\n',
      );
    });

    test('lang null removes the suffix and keeps the design', () {
      expect(
        rewriteCardLines(
          '4 Plains (OTJ) 272 [fr] [perso: Plaine]',
          lineKeys: plains,
          groups: const [
            CardLine(qty: 4, set: 'otj', number: '272', design: 'Plaine'),
          ],
        ),
        '4 Plains (OTJ) 272 [perso: Plaine]',
      );
    });

    test('a round trip gives the text back byte for byte', () {
      const text = '11 Plains (OTJ) 272 [fr]\r\n1 Sol Ring (C21) 263\r\n';
      final split = rewriteCardLines(
        text,
        lineKeys: plains,
        groups: const [
          CardLine(qty: 5, set: 'otj', number: '272', lang: CardLanguage.fr),
          CardLine(qty: 6, set: 'otj', number: '272'),
        ],
      );
      expect(
        rewriteCardLines(
          split,
          lineKeys: plains,
          groups: const [
            CardLine(qty: 11, set: 'otj', number: '272', lang: CardLanguage.fr),
          ],
        ),
        text,
      );
    });
  });
}
