import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/token_section.dart';

void main() {
  const treasure = '1 Treasure (TAFR) 15';
  const soldier = '1 Soldier (TMKC) 3';

  group('writeTokenSection (FT-022)', () {
    test('AC-1 - Appends after a blank line when there is no section', () {
      expect(
        writeTokenSection('1 Sol Ring (C21) 263', [treasure]),
        '1 Sol Ring (C21) 263\n\n// Jetons\n1 Treasure (TAFR) 15\n',
      );
      expect(
        writeTokenSection('1 Sol Ring (C21) 263\n', [treasure, soldier]),
        '1 Sol Ring (C21) 263\n\n// Jetons\n$treasure\n$soldier\n',
        reason: 'a single blank line, even if the text already ends with \\n',
      );
    });

    test('AC-1 - Empty text gets the header first', () {
      expect(writeTokenSection('', [treasure]), '// Jetons\n$treasure\n');
      expect(writeTokenSection('  \n', const []), '// Jetons\n');
    });

    test('AC-1 - Replaces an existing section up to the next // header', () {
      const text =
          '1 Sol Ring (C21) 263\n'
          '// Jetons\n'
          '2 Treasure\n'
          '1 Food\n'
          '// Sideboard\n'
          '1 Lightning Bolt (2ED) 162';
      expect(
        writeTokenSection(text, [treasure]),
        '1 Sol Ring (C21) 263\n'
        '// Jetons\n'
        '$treasure\n'
        '// Sideboard\n'
        '1 Lightning Bolt (2ED) 162',
      );
    });

    test('AC-1 - Replaces a trailing section; empty lines keep the header', () {
      const text =
          '1 Sol Ring (C21) 263\n\n// Tokens :\n2 Treasure (TAFR) 15\n';
      expect(
        writeTokenSection(text, [soldier]),
        '1 Sol Ring (C21) 263\n\n// Tokens :\n$soldier\n',
        reason: 'the header is kept as written',
      );
      expect(
        writeTokenSection(text, const []),
        '1 Sol Ring (C21) 263\n\n// Tokens :\n',
      );
    });

    test('AC-1 - CRLF endings are preserved', () {
      expect(
        writeTokenSection('1 Sol Ring (C21) 263\r\n', [treasure]),
        '1 Sol Ring (C21) 263\r\n\r\n// Jetons\r\n$treasure\r\n',
      );
      expect(
        writeTokenSection('1 Sol Ring\r\n// Jetons\r\n1 Food\r\n', [treasure]),
        '1 Sol Ring\r\n// Jetons\r\n$treasure\r\n',
      );
    });
  });

  test('AC-1 - tokenLine formats like the export', () {
    expect(tokenLine(2, 'Treasure', 'tafr', '15'), '2 Treasure (TAFR) 15');
  });

  test('FT-133 AC-4 - U+2028 endings are seen and preserved', () {
    expect(
      writeTokenSection('1 Sol Ring (C21) 263\u2028', [treasure]),
      '1 Sol Ring (C21) 263\u2028\u2028// Jetons\u2028$treasure\u2028',
    );
    expect(
      writeTokenSection('1 Sol Ring\u2028// Jetons\u20281 Food\u2028', [
        treasure,
      ]),
      '1 Sol Ring\u2028// Jetons\u2028$treasure\u2028',
    );
  });
}
