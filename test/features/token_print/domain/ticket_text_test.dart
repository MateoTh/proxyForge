import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/ticket_text.dart';

/// EN-002 AC-3 : le texte du ticket passe en ASCII imprimable (polices
/// bitmap).
void main() {
  group('EN-002 AC-3 — translittération', () {
    final cases = {
      'Token Creature — Elf Warrior': 'Token Creature - Elf Warrior',
      'Gold–Silver': 'Gold-Silver',
      'Lim-Dûl’s Hex': "Lim-Dul's Hex",
      'Éowyn, Fearless Knight': 'Eowyn, Fearless Knight',
      'Ça sera ñandú': 'Ca sera nandu',
      'Æther': 'AEther',
      'Star ★': 'Star ?',
      '1/1': '1/1',
    };
    cases.forEach((input, expected) {
      test('AC-3 - "$input" → "$expected"', () {
        expect(ticketText(input), expected);
      });
    });
  });

  group('EN-003 AC-2 — texte de règles', () {
    test('AC-2 - mana and tap symbols become parentheses', () {
      expect(
        ticketRules('{2}, {T}, Sacrifice this token: You gain 3 life.'),
        '(2), (T), Sacrifice this token: You gain 3 life.',
      );
      expect(
        ticketRules('{W/U}: Flying — until end of turn.'),
        '(W/U): Flying - until end of turn.',
      );
    });

    test('AC-2 - line breaks are kept', () {
      expect(ticketRules('Flying\nVigilance'), 'Flying\nVigilance');
    });
  });
}
