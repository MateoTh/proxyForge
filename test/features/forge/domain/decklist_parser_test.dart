import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';

import '../../../support/fixtures.dart';

void main() {
  const parser = DecklistParser();

  group('DecklistParser', () {
    test('AC-1 - Full line with x and a non-numeric collector number', () {
      final result = parser.parse('4x Slaughter Specialist (PMID) 122p');

      expect(result.entries, [
        const DeckEntry(
          qty: 4,
          name: 'Slaughter Specialist',
          setCode: 'pmid',
          number: '122p',
        ),
      ]);
      expect(result.unrecognized, isEmpty);
    });

    test('AC-1 - Star and dagger collector numbers survive', () {
      final result = parser.parse(
        '1 Cathar Commando (SLD) 1052★\n1 Sol Ring (C21) 263†',
      );

      expect(result.entries.map((e) => e.number), ['1052★', '263†']);
      expect(result.unrecognized, isEmpty);
    });

    test('AC-1 - Name containing parentheses is not confused with the set', () {
      final result = parser.parse('1 Borrowing 100,000 Arrows (Fo) (PTK) 7');

      expect(
        result.entries.single,
        const DeckEntry(
          qty: 1,
          name: 'Borrowing 100,000 Arrows (Fo)',
          setCode: 'ptk',
          number: '7',
        ),
      );
    });

    test('AC-1 - x separated from the quantity is not part of the name', () {
      final result = parser.parse('4 x Lightning Bolt (2ED) 162');

      expect(result.entries.single.name, 'Lightning Bolt');
      expect(result.entries.single.qty, 4);
    });

    test('AC-2 - Simple line without set', () {
      final result = parser.parse('2 Lightning Bolt');

      expect(result.entries, [const DeckEntry(qty: 2, name: 'Lightning Bolt')]);
      expect(result.entries.single.setCode, isNull);
      expect(result.entries.single.number, isNull);
    });

    test('AC-3 - Blank and comment lines are silently ignored', () {
      final result = parser.parse('\n   \n# commander\n// notes\n');

      expect(result.entries, isEmpty);
      expect(result.unrecognized, isEmpty);
    });

    test('AC-4 - Section header and free text are reported, in order, '
        'with line numbers', () {
      final result = parser.parse(
        'Deck\n1 Sol Ring (C21) 263\nSideboard\nhello world',
      );

      expect(result.entries, hasLength(1));
      expect(result.unrecognized, const [
        UnrecognizedLine(lineNumber: 1, raw: 'Deck'),
        UnrecognizedLine(lineNumber: 3, raw: 'Sideboard'),
        UnrecognizedLine(lineNumber: 4, raw: 'hello world'),
      ]);
    });

    test('AC-4 - Zero quantity is rejected', () {
      final result = parser.parse('0 Sol Ring (C21) 263');

      expect(result.entries, isEmpty);
      expect(result.unrecognized, const [
        UnrecognizedLine(lineNumber: 1, raw: '0 Sol Ring (C21) 263'),
      ]);
    });

    test('AC-1..4 - The reference decklist parses without rejects', () {
      final text = referenceDecklist();
      final expectedLines = text
          .split('\n')
          .map((l) => l.trim())
          .where(
            (l) => l.isNotEmpty && !l.startsWith('#') && !l.startsWith('//'),
          )
          .length;

      final result = parser.parse(text);

      expect(result.unrecognized, isEmpty);
      expect(result.entries, hasLength(expectedLines));
      expect(
        result.entries.every((e) => e.setCode != null && e.number != null),
        isTrue,
        reason: 'deck-test.txt is entirely in the full format',
      );
    });
  });
}
