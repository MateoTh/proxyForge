import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

const parser = DecklistParser();

void main() {
  group('FT-077 AC-1 suffixe [perso: nom] — parseur', () {
    test('a perso suffix is captured among other tags', () {
      final e = parser.parseLine(
        '4 Lightning Bolt (2X2) 117 [Land] [perso: Bolt alter] *F*',
      )!;
      expect(e.qty, 4);
      expect(e.name, 'Lightning Bolt');
      expect(e.setCode, '2x2');
      expect(e.number, '117');
      expect(e.design, 'Bolt alter');
      // Pas encore lié à la bibliothèque : la clé reste l'impression.
      expect(e.designId, isNull);
      expect(e.key, const CardKey('2x2-117'));
    });

    test('case and spacing of the tag do not matter', () {
      expect(
        parser
            .parseLine('4 Lightning Bolt (2X2) 117 [Perso:Bolt alter]')!
            .design,
        'Bolt alter',
      );
      expect(
        parser
            .parseLine('4 Lightning Bolt (2X2) 117 [PERSO :   Bolt   alter ]')!
            .design,
        'Bolt alter',
      );
    });

    test('the last perso suffix wins', () {
      expect(
        parser
            .parseLine('1 Lightning Bolt (2X2) 117 [perso: A] [perso: B]')!
            .design,
        'B',
      );
    });

    test('[perso] alone is an ordinary tag here (FT-078)', () {
      final e = parser.parseLine('2 Dragon de Mateo [perso]')!;
      expect(e.design, isNull);
      expect(e.name, 'Dragon de Mateo');
    });

    test('a simple line keeps its design', () {
      final e = parser.parseLine('4 Lightning Bolt [perso: Bolt alter]')!;
      expect(e.name, 'Lightning Bolt');
      expect(e.setCode, isNull);
      expect(e.design, 'Bolt alter');
    });

    test('lines without the suffix are parsed as before', () {
      final e = parser.parseLine('4 Lightning Bolt (2X2) 117 [Land] *F*')!;
      expect(e.design, isNull);
      expect(
        e,
        const DeckEntry(
          qty: 4,
          name: 'Lightning Bolt',
          setCode: '2x2',
          number: '117',
        ),
      );
    });

    // FT-113 : les jetons et les dos de paire portent un design (pivot de
    // FT-077, qui l'ignorait).
    test('the token section and pair backs carry a design (FT-113)', () {
      final r = parser.parse(
        '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n'
        '// Jetons\n'
        '2 Treasure (TAFR) 15 [perso: Gold]\n'
        '1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: Gold]\n',
      );
      expect(r.entries.map((e) => e.design), ['Bolt alter', 'Gold', null]);
      expect(r.entries.last.back!.design, 'Gold');
    });

    test('a bound entry is keyed by its design', () {
      final e = parser
          .parseLine('4 Lightning Bolt (2X2) 117 [perso: Bolt alter]')!
          .withDesignId('d1');
      expect(e.designId, 'd1');
      expect(e.key, const CardKey('perso-d1'));
      expect(e.printKey, const CardKey('2x2-117'));
    });
  });

  group('FT-077 AC-1 suffixe [perso: nom] — réécriture', () {
    final bolt = {const CardKey('2x2-117')};

    test('a mixed split writes one perso line and one Scryfall line', () {
      expect(
        rewriteCardLines(
          '1 Sol Ring (C21) 263\n4 Lightning Bolt (2X2) 117 [Land]\n',
          lineKeys: bolt,
          groups: const [
            CardLine(qty: 2, set: '2x2', number: '117', design: 'Bolt alter'),
            CardLine(qty: 2, set: '2x2', number: '117'),
          ],
        ),
        '1 Sol Ring (C21) 263\n'
        '2 Lightning Bolt (2X2) 117 [Land] [perso: Bolt alter]\n'
        '2 Lightning Bolt (2X2) 117 [Land]\n',
      );
    });

    test('removing the design drops the suffix and nothing else', () {
      expect(
        rewriteCardLines(
          '4x Lightning Bolt (2X2) 117 [perso: Bolt alter] *F*\r\n',
          lineKeys: bolt,
          groups: const [CardLine(qty: 4, set: '2x2', number: '117')],
        ),
        '4x Lightning Bolt (2X2) 117 *F*\r\n',
      );
    });

    test('a design replaces another, written once', () {
      expect(
        rewriteCardLines(
          '4 Lightning Bolt (2X2) 117 [perso: Old]',
          lineKeys: bolt,
          groups: const [
            CardLine(qty: 4, set: '2x2', number: '117', design: 'Bolt alter'),
          ],
        ),
        '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]',
      );
    });

    test('a round trip gives the original text byte for byte', () {
      const text = '1 Sol Ring (C21) 263\n4 Lightning Bolt (2X2) 117 [Land]\n';
      final split = rewriteCardLines(
        text,
        lineKeys: bolt,
        groups: const [
          CardLine(qty: 2, set: '2x2', number: '117', design: 'Bolt alter'),
          CardLine(qty: 2, set: '2x2', number: '117'),
        ],
      );
      expect(
        rewriteCardLines(
          split,
          lineKeys: bolt,
          groups: const [CardLine(qty: 4, set: '2x2', number: '117')],
        ),
        text,
      );
    });

    test('rewriteDesignName only touches suffixes of that name', () {
      const text =
          '4 Lightning Bolt (2X2) 117 [perso: Bolt alter]\n'
          '1 Sol Ring (C21) 263 [perso: Bolt alter v1]\n'
          '2 Shock (M21) 159 [Perso:bolt ALTER] *F*\n';
      expect(
        rewriteDesignName(text, from: 'Bolt alter', to: 'Bolt alter v2'),
        '4 Lightning Bolt (2X2) 117 [perso: Bolt alter v2]\n'
        '1 Sol Ring (C21) 263 [perso: Bolt alter v1]\n'
        '2 Shock (M21) 159 [perso: Bolt alter v2] *F*\n',
      );
    });

    test('rewriteDesignName with null removes the suffix', () {
      expect(
        rewriteDesignName(
          '4 Lightning Bolt (2X2) 117 [Land] [perso: Bolt alter]\n',
          from: 'Bolt alter',
          to: null,
        ),
        '4 Lightning Bolt (2X2) 117 [Land]\n',
      );
    });
  });
}
