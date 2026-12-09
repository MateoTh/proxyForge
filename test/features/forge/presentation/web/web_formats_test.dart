import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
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

  group('FT-089 AC-6 — webCardsMeta', () {
    const a4 = PrintSettings(paper: PaperSize.a4);

    test('AC-6 - Cards and pages', () {
      expect(a4.bleed, Bleed.mm1);
      expect(webCardsMeta(71, a4, pages: true), '71 cartes · 8 pages A4');
      expect(webCardsMeta(71, a4, pages: false), '71 cartes');
      expect(webCardsMeta(25, a4, pages: true), '25 cartes · 3 pages A4');
      expect(webCardsMeta(9, a4, pages: true), '9 cartes · 1 page A4');
      expect(
        webCardsMeta(1, const PrintSettings(paper: PaperSize.a3), pages: true),
        '1 carte · 1 page A3',
      );
    });

    test('AC-6 - Zero card has no pages', () {
      expect(webCardsMeta(0, a4, pages: true), '0 carte');
      expect(webCardsMeta(0, a4, pages: false), '0 carte');
    });

    test('AC-6 - Other papers use their label', () {
      for (final paper in PaperSize.values) {
        final meta = webCardsMeta(10, PrintSettings(paper: paper), pages: true);
        expect(meta, startsWith('10 cartes · '));
        expect(meta, endsWith(' ${paper.label}'));
      }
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

  group('FT-089 AC-6 — webMosaicEntries', () {
    test('AC-6 - Mosaic entries merge duplicates and keep order', () {
      final entries = webMosaicEntries(
        parser.parse(
          '2 Sol Ring (C21) 263\n1 Plains (OTJ) 272\n1 Sol Ring (C21) 263',
        ),
        8,
      );
      expect(entries.map((e) => (e.name, e.qty)), [
        ('Sol Ring', 3),
        ('Plains', 1),
      ]);
    });

    test('AC-6 - A name-only line merges on its name, case ignored', () {
      final entries = webMosaicEntries(
        parser.parse('1 Lightning Bolt\n2 lightning bolt'),
        8,
      );
      expect(entries.single.qty, 3);
      expect(entries.single.name, 'Lightning Bolt');
    });

    test('AC-6 - Same printing in two languages makes two tiles', () {
      final entries = webMosaicEntries(
        parser.parse('1 Sol Ring (C21) 263\n1 Sol Ring (C21) 263 [fr]'),
        8,
      );
      expect(entries, hasLength(2));
    });

    test('AC-6 - Token section lines count like the others', () {
      final result = parser.parse(
        '1 Sol Ring (C21) 263\n// Jetons\n1 Treasure (TOTJ) 14',
      );
      final entries = webMosaicEntries(result, 8);
      expect(entries.map((e) => e.name), ['Sol Ring', 'Treasure']);
      expect(webCountLine(result), '2 lignes, 2 cartes reconnues');
    });

    test('AC-6 - Mosaic entries stop at max', () {
      final text = [for (var i = 1; i <= 12; i++) '1 Card $i (SET) $i']
          .join('\n');
      final entries = webMosaicEntries(parser.parse(text), 5);
      expect(entries.map((e) => e.name), [
        'Card 1',
        'Card 2',
        'Card 3',
        'Card 4',
        'Card 5',
      ]);
    });

    test('AC-5 - The example gives the 8 showcase tiles', () {
      final entries = webMosaicEntries(parser.parse(webExampleDecklist), 8);
      expect(entries.map((e) => (e.setCode, e.number, e.qty)), [
        ('otj', '211', 1),
        ('who', '212', 1),
        ('mom', '241', 1),
        ('znr', '39', 1),
        ('c21', '263', 1),
        ('c20', '237', 1),
        ('otj', '272', 11),
        ('otj', '274', 8),
      ]);
    });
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
      final all = [
        ...webShowcaseSheet,
        ...webShowcaseFan,
        webShowcaseFlipFront,
        webShowcaseFlipBack,
        ...webShowcaseMobile,
      ];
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
      expect(webShowcaseFan.map((c) => c.name), [
        'Skyclave Apparition',
        'Swords to Plowshares',
        'Kambal, Profiteering Mayor',
      ]);
      expect(webShowcaseFlipFront.name, 'Invasion of Tolvada');
      expect(webShowcaseFlipBack.name, 'The Broken Sky');
      expect(webShowcaseFlipBack.image.path, startsWith('/normal/back/'));
      expect(webShowcaseMobile.map((c) => c.name), [
        'Swords to Plowshares',
        'Kambal, Profiteering Mayor',
        'Invasion of Tolvada',
      ]);
      // 9 URL distinctes : 8 cartes, plus le verso de Tolvada (Plains est
      // en double sur la planche).
      expect(all.map((c) => c.image).toSet(), hasLength(9));
    });

    test('Copy - Mentions and hero', () {
      expect(webHeroTitle, 'Vos proxies Magic, prêts à imprimer.');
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
      expect(webSteps.map((s) => s.$1), [
        'Collez votre decklist',
        'Choisissez les impressions',
        'Imprimez et découpez',
      ]);
      expect(webDeliverables, hasLength(5));
      expect(webGuarantees, hasLength(3));
    });
  });
}
