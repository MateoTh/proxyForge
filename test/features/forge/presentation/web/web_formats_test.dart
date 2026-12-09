import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

/// FT-089 AC-6 : comptes, pages, URL d'images et entrées de la mosaïque de
/// l'accueil web — fonctions pures.
void main() {
  const parser = DecklistParser();
  DeckEntry entry(String line) => parser.parse(line).entries.single;

  group('FT-089 AC-6 — webCountLine', () {
    test('AC-6 - Count line', () {
      expect(
        webCountLine(parser.parse(webExampleDecklist)),
        '8 lignes, 25 cartes reconnues',
      );
    });

    test('AC-6 - Count line, singular', () {
      expect(
        webCountLine(parser.parse('1 Sol Ring (C21) 263')),
        '1 ligne, 1 carte reconnue',
      );
    });

    test('AC-6 - One line, several cards', () {
      expect(
        webCountLine(parser.parse('4 Lightning Bolt (2ED) 162')),
        '1 ligne, 4 cartes reconnues',
      );
    });

    test('AC-6 - Nothing recognised', () {
      expect(webCountLine(parser.parse('bonjour')), 'Aucune carte reconnue');
      expect(webNoCardRecognized, 'Aucune carte reconnue');
    });
  });

  group('FT-089 AC-6 — URL des images', () {
    test('AC-6 - Image URL of a printing', () {
      expect(
        webCardImageUrl('mom', '241', back: true).toString(),
        'https://api.scryfall.com/cards/mom/241'
        '?format=image&version=normal&face=back',
      );
      expect(
        webCardImageUrl('otj', '211').toString(),
        'https://api.scryfall.com/cards/otj/211?format=image&version=normal',
      );
      expect(
        webEntryImageUrl(entry('1 Sol Ring (C21) 263 [fr]')).toString(),
        'https://api.scryfall.com/cards/c21/263/fr'
        '?format=image&version=normal',
      );
    });

    test('AC-6 - The collector number is encoded', () {
      final url = webEntryImageUrl(entry('1 Thalia (PLST) 1052★'))!;
      expect(url.host, 'api.scryfall.com');
      expect(url.pathSegments, ['cards', 'plst', '1052★']);
      expect(url.toString(), contains('1052%E2%98%85'));
    });

    test('AC-6 - A name-only line has no image URL', () {
      expect(webEntryImageUrl(entry('1 Lightning Bolt')), isNull);
    });

    test(
      'AC-6 - A pair line shows its front, a custom design its printing',
      () {
        expect(
          webEntryImageUrl(entry('2 Treasure (TAFR) 15 // Soldier (TMKC) 3'))
              .toString(),
          'https://api.scryfall.com/cards/tafr/15?format=image&version=normal',
        );
        expect(
          webEntryImageUrl(
            entry('1 Lightning Bolt (2ED) 162 [perso: Bolt alter]'),
          ).toString(),
          'https://api.scryfall.com/cards/2ed/162?format=image&version=normal',
        );
      },
    );
  });

  group('FT-089 — copie et vitrine figées', () {
    test('AC-5 - The example decklist', () {
      expect(webExampleDecklist.split('\n'), [
        '1 Kambal, Profiteering Mayor (OTJ) 211',
        '1 Swords to Plowshares (WHO) 212',
        '1 Invasion of Tolvada (MOM) 241',
        '1 Skyclave Apparition (ZNR) 39',
        '1 Sol Ring (C21) 263',
        '1 Arcane Signet (C20) 237',
        '11 Plains (OTJ) 272',
        '8 Swamp (OTJ) 274',
      ]);
    });

    test('AC-3 - Showcase images are fixed cards.scryfall.io URLs', () {
      // FT-105 : seule la planche reste (vitrine, éventail et décor
      // téléphone retirés).
      final all = webShowcaseSheet;
      for (final card in all) {
        expect(card.image.host, 'cards.scryfall.io', reason: card.name);
        expect(card.image.path, startsWith('/normal/'), reason: card.name);
      }
      expect(webShowcaseSheet.map((c) => c.name), [
        'Kambal, Profiteering Mayor',
        'Swords to Plowshares',
        'Invasion of Tolvada',
        'Skyclave Apparition',
        'Sol Ring',
        'Arcane Signet',
        'Plains',
        'Plains',
        'Swamp',
      ]);
      // 8 URL distinctes : Plains est en double sur la planche.
      expect(all.map((c) => c.image).toSet(), hasLength(8));
    });

    test('Copy - Mentions and hero', () {
      expect(
        webHeroTitleLead + webHeroTitleAccent,
        'Vos proxies Magic, prêts à imprimer.',
      );
      expect(
        webMentionLong,
        'Proxies pour un usage personnel — jouer entre amis, tester un '
        'deck —, pas pour la revente. Images et données : Scryfall. '
        'Magic: The Gathering est une marque de Wizards of the Coast ; '
        "proxyforge n'y est pas affilié.",
      );
      expect(
        webMentionShort,
        'Usage personnel, pas de revente. Images et données : Scryfall. '
        'Magic: The Gathering est une marque de Wizards of the Coast ; '
        "proxyforge n'y est pas affilié.",
      );
    });
  });
}
