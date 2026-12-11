import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';

/// FIX du 2026-12-11 (décision de Matéo) : « une ligne sans quantité vaut un
/// exemplaire » ne valait que pour Magic (bug du 2026-12-10). La règle vaut
/// maintenant pour tous les jeux : majuscule initiale, pas un en-tête.
void main() {
  List<String> cards(DeckParser p, String text) => [
    for (final e in p.parse(text).entries)
      '${e.qty} ${e.name}${e.setCode == null ? '' : ' ${e.setCode} ${e.number}'}',
  ];
  List<String> refused(DeckParser p, String text) => [
    for (final u in p.parse(text).unrecognized) u.raw,
  ];

  group('Pokémon', () {
    const p = PokemonDecklistParser();
    test('a line without quantity is one copy, printing kept', () {
      expect(cards(p, 'Arven\nCharizard ex OBF 125\n2 Pidgeot ex OBF 164'), [
        '1 Arven',
        '1 Charizard ex obf 125',
        '2 Pidgeot ex obf 164',
      ]);
    });
    test('headers and free text are not cards', () {
      const text = 'Pokémon: 5\nTrainer: 8\nTotal Cards: 60\nbonjour';
      expect(cards(p, text), isEmpty);
      expect(refused(p, text), contains('bonjour'));
    });
  });

  group('Lorcana', () {
    const p = LorcanaDecklistParser();
    test('a line without quantity is one copy, printing kept', () {
      expect(
        cards(
          p,
          'Elsa - Snow Queen\nLet It Go\nTinker Bell - Giant Fairy #1-216',
        ),
        [
          '1 Elsa - Snow Queen',
          '1 Let It Go',
          '1 Tinker Bell - Giant Fairy 1 216',
        ],
      );
    });
    test('free text is not a card', () {
      expect(cards(p, 'bonjour la liste'), isEmpty);
    });
  });

  group('Yu-Gi-Oh!', () {
    const p = YugiohDeckParser();
    test('a line without quantity is one copy', () {
      expect(cards(p, 'Dark Magician\n3 Effect Veiler\nS:P Little Knight'), [
        '1 Dark Magician',
        '3 Effect Veiler',
        '1 S:P Little Knight',
      ]);
    });
    test('headers are not cards', () {
      const text =
          '== MONSTER CARDS (2 cards) ==\n2 Effect Veiler\nSide Deck\n1 Typhoon';
      expect(cards(p, text), ['2 Effect Veiler', '1 Typhoon']);
      expect(refused(p, text), isEmpty);
    });
    test('the real decks read as before', () {
      for (final f in ['ycs_santiago_748906.txt', 'ycs_santiago_748906.ydk']) {
        final r = p.parse(File('test/fixtures/yugioh/$f').readAsStringSync());
        expect(r.entries.fold(0, (s, e) => s + e.qty), 71, reason: f);
        expect(r.unrecognized, isEmpty, reason: f);
      }
    });
  });

  group('Riftbound', () {
    const p = RiftboundDecklistParser();
    test('a line without quantity is one copy, printing kept', () {
      expect(
        cards(
          p,
          'Legend:\nVolibear, Relentless Storm\nMainDeck:\n3 Vi, Destructive',
        ),
        ['1 Volibear, Relentless Storm', '3 Vi, Destructive'],
      );
    });
    test('headers are not cards; the real deck reads as before', () {
      final r = p.parse(
        File('test/fixtures/riftbound/piltover_akali_sideboard.txt')
            .readAsStringSync(),
      );
      expect(r.unrecognized, isEmpty);
      expect(r.entries.any((e) => e.name.contains(':')), isFalse);
      final v = p.parse(
        File('test/fixtures/riftbound/piltover_volibear.txt')
            .readAsStringSync(),
      );
      expect(v.entries.fold(0, (s, e) => s + e.qty), 56);
    });
  });

  test('a lowercase line stays refused everywhere, as in Magic', () {
    for (final p in <DeckParser>[
      const PokemonDecklistParser(),
      const LorcanaDecklistParser(),
      const YugiohDeckParser(),
      const RiftboundDecklistParser(),
    ]) {
      expect(cards(p, 'dragon fodder'), isEmpty, reason: '$p');
    }
  });
}
