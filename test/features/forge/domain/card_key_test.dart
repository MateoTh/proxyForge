import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/file_name_slug.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

void main() {
  group('CardKey', () {
    test('AC-5 - Key from set and number', () {
      const entry = DeckEntry(
        qty: 1,
        name: 'Adrix et Nev, jumemages',
        setCode: 'c21',
        number: '336',
      );

      expect(entry.key, const CardKey('c21-336'));
    });

    test('AC-5 - Key from name when set is missing', () {
      const entry = DeckEntry(qty: 1, name: 'Fire // Ice');

      expect(entry.key, const CardKey('name-Fire Ice'));
    });

    test('AC-5 - Same set and number give the same key whatever the name', () {
      const a = DeckEntry(qty: 1, name: 'Bolt', setCode: '2ed', number: '162');
      const b = DeckEntry(
        qty: 4,
        name: 'Lightning Bolt',
        setCode: '2ed',
        number: '162',
      );

      expect(a.key, b.key);
    });
  });

  group('slug', () {
    test('AC-5 - Slug strips forbidden characters and control chars', () {
      expect(slug('A<b>c:d"e/f\\g|h?i*j\t'), 'Abcdefghij');
    });

    test('AC-5 - Slug trims and collapses a double space', () {
      expect(slug('  Fire // Ice  '), 'Fire Ice');
    });
  });
}
