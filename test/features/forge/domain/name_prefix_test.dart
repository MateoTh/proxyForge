import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';
import 'package:proxyforge/features/forge/domain/name_prefix.dart';

/// FT-140 : comparer un début de nom sans la casse, les accents ni les
/// apostrophes (Q1).
void main() {
  group('foldName', () {
    test('ignores case, accents, ligatures, apostrophes and spaces', () {
      expect(foldName('  Lim-Dûl’s   Vault '), 'lim-duls vault');
      expect(foldName("L'Œil de Æther"), 'loeil de aether');
      expect(foldName('Évoli'), 'evoli');
      // Accent écrit à part (NFD), comme le donne macOS.
      expect(foldName('E\u0301voli'), 'evoli');
    });
  });

  group('prefixLength', () {
    test('counts the letters of the name the query covers', () {
      expect(prefixLength('Lightning Bolt', 'light'), 5);
      expect(prefixLength('Évoli', 'EVO'), 3);
      expect(prefixLength("Urza's Saga", 'urzas'), 6);
      expect(prefixLength('Œil', 'oei'), 2);
      expect(prefixLength('Lightning Bolt', 'lightning '), 9);
    });

    test('is null when the name starts otherwise', () {
      expect(prefixLength('Lightning Bolt', 'bolt'), isNull);
      expect(prefixLength('Sol', 'sol ring'), isNull);
    });
  });

  group('rankSuggestions', () {
    CardSuggestion s(String name, [String? printed]) =>
        CardSuggestion(name: name, printedName: printed);

    test('keeps the prefixes, the exact name first, then the order given', () {
      final ranked = rankSuggestions([
        s('Lightning Helix'),
        s('Chain Lightning'),
        s('Lightning'),
        s('Lightning Bolt'),
      ], 'lightning');
      expect(
        [for (final c in ranked) c.name],
        ['Lightning', 'Lightning Helix', 'Lightning Bolt'],
      );
    });

    test('sorts by the shown name when asked, one row per name', () {
      final ranked = rankSuggestions(
        [
          s('Vulpix', 'Goupix'),
          s('Golem', 'Grolem'),
          s('Golett', 'Gringolem'),
          s('Golem', 'Grolem'),
        ],
        'g',
        alphabetical: true,
      );
      expect([for (final c in ranked) c.name], ['Vulpix', 'Golett', 'Golem']);
    });
  });

  test('shows the name that starts like the query', () {
    const bolt = CardSuggestion(name: 'Lightning Bolt', printedName: 'Foudre');
    expect(bolt.labelFor('fou'), 'Foudre');
    expect(bolt.labelFor('lig'), 'Lightning Bolt');
  });
}
