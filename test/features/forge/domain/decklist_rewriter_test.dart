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
}
