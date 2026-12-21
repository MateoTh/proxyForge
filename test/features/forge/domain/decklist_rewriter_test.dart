import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

void main() {
  group('rewriteDecklist', () {
    test('AC-5 - Full line rewritten, everything else intact', () {
      const text =
          "Deck\r\n4x Nadier's Nightblade (CMR) 136\r\n1 Sol Ring (C21) 263\r\n# note\r\n";

      final out = rewriteDecklist(
        text,
        key: const CardKey('cmr-136'),
        set: 'cmm',
        number: '641',
      );

      expect(
        out,
        "Deck\r\n4x Nadier's Nightblade (CMM) 641\r\n1 Sol Ring (C21) 263\r\n# note\r\n",
      );
    });

    test('AC-5 - Simple line gains set and number', () {
      expect(
        rewriteDecklist(
          '1 Sol Ring',
          key: const CardKey('name-Sol Ring'),
          set: 'c21',
          number: '263',
        ),
        '1 Sol Ring (C21) 263',
      );
    });

    test('A line without quantity keeps none (one copy)', () {
      expect(
        rewriteDecklist(
          'Sol Ring [Ramp]',
          key: const CardKey('name-Sol Ring'),
          set: 'c21',
          number: '263',
        ),
        'Sol Ring (C21) 263 [Ramp]',
      );
    });

    test('AC-5 - Every line of the same key is rewritten, spacing preserved', () {
      const text =
          '  1 Sol Ring (C21) 263  \n2 Sol Ring (C21) 263\n1 Lightning Bolt (2ED) 162';

      final out = rewriteDecklist(
        text,
        key: const CardKey('c21-263'),
        set: 'plst',
        number: 'C21-263',
      );

      expect(
        out,
        '  1 Sol Ring (PLST) C21-263  \n2 Sol Ring (PLST) C21-263\n1 Lightning Bolt (2ED) 162',
      );
    });

    test('FT-023 AC-1 - A pair line is left untouched', () {
      const text =
          '1 Treasure (TAFR) 15\n// Jetons\n2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n';

      final out = rewriteDecklist(
        text,
        key: const CardKey('tafr-15'),
        set: 'txln',
        number: '7',
      );

      expect(
        out,
        '1 Treasure (TXLN) 7\n// Jetons\n2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n',
      );
    });

    test('FT-026 AC-2 - Export suffixes survive the rewrite', () {
      const text = '1x Sol Ring (msc) 212 [Ramp]\n1 Island (mh2) 483 *F*';

      final out = rewriteDecklist(
        text,
        key: const CardKey('msc-212'),
        set: 'c21',
        number: '263',
      );

      expect(out, '1x Sol Ring (C21) 263 [Ramp]\n1 Island (mh2) 483 *F*');
      expect(
        rewriteDecklist(
          '1 Island (mh2) 483 *F* [Land]',
          key: const CardKey('mh2-483'),
          set: 'hob',
          number: '190',
        ),
        '1 Island (HOB) 190 *F* [Land]',
      );
    });

    test('AC-5 - Unknown key changes nothing', () {
      const text = '1 Sol Ring (C21) 263\nSideboard\n';
      expect(
        rewriteDecklist(
          text,
          key: const CardKey('xxx-1'),
          set: 'a',
          number: '1',
        ),
        text,
      );
    });
  });

  group('FT-065 AC-1 rewriteCardLines', () {
    final plains = {const CardKey('otj-272')};
    const split = [
      CardLine(qty: 5, set: 'otj', number: '272'),
      CardLine(qty: 6, set: 'blb', number: '262'),
    ];

    test('one line per group, in place, other lines byte for byte', () {
      const text =
          '1 Sol Ring (C21) 263\r\n11 Plains (OTJ) 272\r\n4 Lightning Bolt (2ED) 162\r\n';
      expect(
        rewriteCardLines(text, lineKeys: plains, groups: split),
        '1 Sol Ring (C21) 263\r\n5 Plains (OTJ) 272\r\n6 Plains (BLB) 262\r\n'
        '4 Lightning Bolt (2ED) 162\r\n',
      );
    });

    test('a line without quantity gains the group quantities', () {
      expect(
        rewriteCardLines(
          'Plains (OTJ) 272\n1 Sol Ring',
          lineKeys: plains,
          groups: split,
        ),
        '5 Plains (OTJ) 272\n6 Plains (BLB) 262\n1 Sol Ring',
      );
    });

    test('x, spacing and export tags of the template line are kept', () {
      expect(
        rewriteCardLines(
          '  4x Plains (OTJ) 272 [Land] *F*',
          lineKeys: plains,
          groups: const [
            CardLine(qty: 1, set: 'otj', number: '272'),
            CardLine(qty: 3, set: 'dsk', number: '272'),
          ],
        ),
        '  1x Plains (OTJ) 272 [Land] *F*\n  3x Plains (DSK) 272 [Land] *F*',
      );
    });

    test('scattered lines of the card are gathered at the first one', () {
      const text =
          '4 Plains (OTJ) 272\n1 Sol Ring (C21) 263\n7 Plains (BLB) 262\n';
      expect(
        rewriteCardLines(
          text,
          lineKeys: {const CardKey('otj-272'), const CardKey('blb-262')},
          groups: const [
            CardLine(qty: 4, set: 'otj', number: '272'),
            CardLine(qty: 4, set: 'blb', number: '262'),
            CardLine(qty: 3, set: 'dsk', number: '272'),
          ],
        ),
        '4 Plains (OTJ) 272\n4 Plains (BLB) 262\n3 Plains (DSK) 272\n'
        '1 Sol Ring (C21) 263\n',
      );
    });

    test('a simple line gains set and number', () {
      expect(
        rewriteCardLines(
          '11 Plains\n',
          lineKeys: {DeckEntry(qty: 11, name: 'Plains').key},
          groups: split,
        ),
        '5 Plains (OTJ) 272\n6 Plains (BLB) 262\n',
      );
    });

    test('pair lines and the token section are left alone', () {
      const text =
          '11 Plains (OTJ) 272\n// Jetons\n1 Plains (OTJ) 272\n'
          '2 Treasure (TAFR) 15 // Plains (OTJ) 272\n';
      expect(
        rewriteCardLines(text, lineKeys: plains, groups: split),
        '5 Plains (OTJ) 272\n6 Plains (BLB) 262\n// Jetons\n1 Plains (OTJ) 272\n'
        '2 Treasure (TAFR) 15 // Plains (OTJ) 272\n',
      );
    });

    test('splitting then regrouping gives the original text back', () {
      const text = 'Deck\n11 Plains (OTJ) 272\n1 Sol Ring (C21) 263';
      final split1 = rewriteCardLines(text, lineKeys: plains, groups: split);
      expect(
        rewriteCardLines(
          split1,
          lineKeys: {const CardKey('otj-272'), const CardKey('blb-262')},
          groups: const [CardLine(qty: 11, set: 'otj', number: '272')],
        ),
        text,
      );
    });
  });

  group('FT-133 AC-4 Unicode separators are kept as written', () {
    test('Scenario: AC-4 - rewriteDecklist keeps U+2028 and U+2029', () {
      // Given trois cartes séparées par U+2028 puis U+2029
      const text =
          '32 Mountain (DMU) 280\u20281 Giada, Font of Hope\u2029'
          '1 Sol Ring';

      // When je choisis l'impression SNC 15 de Giada
      final out = rewriteDecklist(
        text,
        key: const CardKey('name-Giada, Font of Hope'),
        set: 'snc',
        number: '15',
      );

      // Then seule la ligne de Giada change, séparateurs à leur place
      expect(
        out,
        '32 Mountain (DMU) 280\u20281 Giada, Font of Hope (SNC) 15\u2029'
        '1 Sol Ring',
      );
    });

    test('rewriteCardLines splits one line, separators byte for byte', () {
      const text =
          '1 Sol Ring (C21) 263\u202811 Plains (OTJ) 272\u2029'
          '4 Lightning Bolt (2ED) 162\u2028';
      expect(
        rewriteCardLines(
          text,
          lineKeys: {const CardKey('otj-272')},
          groups: const [
            CardLine(qty: 5, set: 'otj', number: '272'),
            CardLine(qty: 6, set: 'blb', number: '262'),
          ],
        ),
        '1 Sol Ring (C21) 263\u20285 Plains (OTJ) 272\u2029'
        '6 Plains (BLB) 262\u20294 Lightning Bolt (2ED) 162\u2028',
      );
    });

    test('rewriteDesignName renames on both sides of a separator', () {
      expect(
        rewriteDesignName(
          '1 Sol Ring [perso: Foil]\u20281 Island\u20291 Forest [perso: foil]',
          from: 'foil',
          to: 'Chrome',
        ),
        '1 Sol Ring [perso: Chrome]\u20281 Island\u2029'
        '1 Forest [perso: Chrome]',
      );
    });
  });
}
