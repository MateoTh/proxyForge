import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

/// FT-139 AC-2 / AC-3 : le suffixe d'une carte à un exemplaire, et celui de
/// chaque ligne d'une carte répartie ; le reste octet pour octet.
void main() {
  final byName = {const CardKey('name-Valki, God of Lies')};
  final khm = {const CardKey('khm-114')};

  group('FT-139 AC-2 rewriteCardSides', () {
    test('Scenario: choisir « Avant » ne change que le suffixe', () {
      expect(
        rewriteCardSides(
          '1 Valki, God of Lies\r\n4 Lightning Bolt\r\n',
          lineKeys: byName,
          sides: TwoSidedPrint.front,
        ),
        '1 Valki, God of Lies [côtés: avant]\r\n4 Lightning Bolt\r\n',
      );
    });

    test('Scenario: revenir au réglage', () {
      expect(
        rewriteCardSides(
          '1 Valki, God of Lies (KHM) 114 [fr] [côtés: avant]',
          lineKeys: khm,
          sides: null,
        ),
        '1 Valki, God of Lies (KHM) 114 [fr]',
      );
    });

    test('every line of the card, U+2028 kept', () {
      expect(
        rewriteCardSides(
          '1 Valki, God of Lies\u20281 Sol Ring\u20282x Valki, God of Lies (KHM) 114 [fr]',
          lineKeys: {...byName, ...khm},
          sides: TwoSidedPrint.back,
        ),
        '1 Valki, God of Lies [côtés: arrière]\u20281 Sol Ring\u2028'
        '2x Valki, God of Lies (KHM) 114 [fr] [côtés: arrière]',
      );
    });

    test('tokens, pairs and comments are left alone', () {
      const text =
          '# Valki, God of Lies\n'
          '1 Valki, God of Lies (KHM) 114 // Soldier (TMKC) 3\n'
          '// Jetons\n'
          '1 Valki, God of Lies (KHM) 114\n';
      expect(
        rewriteCardSides(text, lineKeys: khm, sides: TwoSidedPrint.front),
        text,
      );
    });
  });

  group('FT-139 AC-3 — les autres retouches le gardent', () {
    test('rewriteCardLines: on every line, after the other tags', () {
      expect(
        rewriteCardLines(
          '2 Valki, God of Lies (KHM) 114 [côtés: avant]\n',
          lineKeys: khm,
          groups: const [
            CardLine(
              qty: 1,
              set: 'khm',
              number: '114',
              sides: TwoSidedPrint.front,
            ),
            CardLine(
              qty: 1,
              set: 'khm',
              number: '286',
              lang: CardLanguage.fr,
              design: 'Alt',
              sides: TwoSidedPrint.front,
            ),
          ],
        ),
        '1 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
        '1 Valki, God of Lies (KHM) 286 [fr] [perso: Alt] [côtés: avant]\n',
      );
    });

    test('rewriteCardLines: a line without sides loses the tag', () {
      expect(
        rewriteCardLines(
          '2 Valki, God of Lies (KHM) 114 [côtés: arrière]\n',
          lineKeys: khm,
          groups: const [
            CardLine(
              qty: 1,
              set: 'khm',
              number: '114',
              sides: TwoSidedPrint.back,
            ),
            CardLine(qty: 1, set: 'khm', number: '114'),
          ],
        ),
        '1 Valki, God of Lies (KHM) 114 [côtés: arrière]\n'
        '1 Valki, God of Lies (KHM) 114\n',
      );
    });

    test('rewriteCardLines: an unknown value stays, a one-sided card too', () {
      const line = CardLine(qty: 1, set: 'cmm', number: '410');
      expect(
        rewriteCardLines(
          '1 Sol Ring (C21) 263 [côtés: haut]\n',
          lineKeys: {const CardKey('c21-263')},
          groups: const [line],
        ),
        '1 Sol Ring (CMM) 410 [côtés: haut]\n',
      );
      expect(
        rewriteCardLines(
          '1 Sol Ring (C21) 263 [côtés: avant]\n',
          lineKeys: {const CardKey('c21-263')},
          groups: const [line],
          keepSides: true,
        ),
        '1 Sol Ring (CMM) 410 [côtés: avant]\n',
      );
    });

    test('stepCardLine: the last line that [where] accepts', () {
      const text =
          '1 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
          '1 Valki, God of Lies (KHM) 114\n';
      expect(
        stepCardLine(
          text,
          lineKeys: khm,
          delta: 1,
          where: (e) => e.sides == TwoSidedPrint.front,
        ),
        '2 Valki, God of Lies (KHM) 114 [côtés: avant]\n'
        '1 Valki, God of Lies (KHM) 114\n',
      );
    });
  });
}
