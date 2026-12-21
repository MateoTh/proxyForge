import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_lines.dart';

/// FT-133 : le découpage en lignes partagé par les cinq analyseurs et la
/// réécriture.
void main() {
  group('FT-133 decklistLines', () {
    test('AC-6 - same lines as LineSplitter for \\n, \\r and \\r\\n', () {
      for (final text in const [
        '',
        'a',
        'a\n',
        'a\nb',
        'a\r\nb\r\n',
        'a\rb',
        '\n',
        '\n\n',
        'a\n\nb\n\n',
        '\r\n\r\na',
        ' a \n\tb',
      ]) {
        expect(
          decklistLines(text),
          const LineSplitter().convert(text),
          reason: jsonEncode(text),
        );
      }
    });

    test('AC-1 / AC-2 - U+2028 and U+2029 end a line', () {
      expect(decklistLines('a\u2028b\u2029c'), ['a', 'b', 'c']);
      expect(decklistLines('a\u2028\u2029b\u2028'), ['a', '', 'b']);
      expect(decklistLines('a\r\n\u2028b'), ['a', '', 'b']);
    });
  });

  group('FT-133 decklistRows', () {
    test('AC-4 - lines and endings rebuild the text, character for '
        'character', () {
      for (final text in const [
        '',
        'a',
        'a\n',
        'a\r\nb\u2028c\u2029d\re',
        '\u2028\u2028a\u2029',
      ]) {
        final rows = decklistRows(text);
        expect(
          rows.map((r) => '${r.$1}${r.$2}').join(),
          text,
          reason: jsonEncode(text),
        );
        expect(rows.map((r) => r.$1), decklistLines(text));
      }
    });

    test('AC-4 - each ending is the one written', () {
      expect(decklistRows('a\r\nb\u2028c\u2029d'), const [
        ('a', '\r\n'),
        ('b', '\u2028'),
        ('c', '\u2029'),
        ('d', ''),
      ]);
    });
  });
}
