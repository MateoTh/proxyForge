import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

/// FT-139 AC-1 : le suffixe `[côtés: …]` d'une ligne.
void main() {
  const parser = DecklistParser();
  DeckEntry? line(String s, {DeckSection section = DeckSection.main}) =>
      parser.parseLine(s, section: section);

  group('FT-139 AC-1 — lecture', () {
    test('Scenario: le suffixe est lu', () {
      final e = line('2 Valki, God of Lies (KHM) 114 [Cotes : AVANT]')!;
      expect(e.sides, TwoSidedPrint.front);
      expect(e.name, 'Valki, God of Lies');
      expect(e.key, const CardKey('khm-114'));
      expect(e.qty, 2);
    });

    for (final (tag, value) in [
      ('[côtés: avant]', TwoSidedPrint.front),
      ('[côtés: arrière]', TwoSidedPrint.back),
      ('[côtés: les deux]', TwoSidedPrint.both),
      ('[CÔTÉS: ARRIÈRE]', TwoSidedPrint.back),
      ('[cotes:arriere]', TwoSidedPrint.back),
      ('[ côtés :  les   deux ]', TwoSidedPrint.both),
      ('[sides: front]', TwoSidedPrint.front),
      ('[Sides: Back]', TwoSidedPrint.back),
      ('[sides: both]', TwoSidedPrint.both),
      // Accents décomposés (texte copié depuis macOS).
      ('[co\u0302te\u0301s: arrie\u0300re]', TwoSidedPrint.back),
    ]) {
      test('$tag → ${value.name}', () {
        expect(line('1 Valki (KHM) 114 $tag')!.sides, value);
        expect(line('1 Valki $tag')!.sides, value);
      });
    }

    test('Scenario: valeur inconnue', () {
      final e = line('1 Valki, God of Lies (KHM) 114 [côtés: haut]')!;
      expect(e.sides, isNull);
      expect(e.key, const CardKey('khm-114'));
    });

    test('language, design and sides on one line, in any order', () {
      for (final tags in [
        '[fr] [perso: Alt] [côtés: avant]',
        '[côtés: avant] [perso: Alt] [fr] *F*',
      ]) {
        final e = line('1 Valki (KHM) 114 $tags')!;
        expect(e.sides, TwoSidedPrint.front);
        expect(e.lang, CardLanguage.fr);
        expect(e.design, 'Alt');
      }
    });

    test('several on a line: the last one wins', () {
      expect(
        line('1 Valki (KHM) 114 [côtés: avant] [côtés: arrière]')!.sides,
        TwoSidedPrint.back,
      );
    });

    test('tokens and pairs ignore it', () {
      expect(
        line(
          '1 Incubator (TMOM) 14 [côtés: avant]',
          section: DeckSection.tokens,
        )!.sides,
        isNull,
      );
      final pair = line(
        '1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [côtés: avant]',
      )!;
      expect(pair.back, isNotNull);
      expect(pair.sides, isNull);
    });

    test('the copies of an entry keep it', () {
      final e = line('1 Valki (KHM) 114 [côtés: avant]')!;
      expect(e.withDesignId('d').sides, TwoSidedPrint.front);
      expect(
        e.withResolvedLanguage(CardLanguage.fr).sides,
        TwoSidedPrint.front,
      );
      expect(e, isNot(line('1 Valki (KHM) 114')));
    });
  });

  test('FT-139 AC-1 — the other games ignore it and read the line', () {
    for (final (DeckParser p, String s) in [
      (const PokemonDecklistParser(), '2 Charizard ex OBF 125'),
      (const LorcanaDecklistParser(), '2 Elsa - Snow Queen'),
      (const RiftboundDecklistParser(), '2 Jinx, Rebel'),
      (const YugiohDeckParser(), '2 Dark Magician'),
    ]) {
      final plain = p.parseLine(s);
      expect(plain, isNotNull, reason: s);
      expect(p.parseLine('$s [côtés: avant]'), plain, reason: s);
    }
  });

  group('FT-139 AC-2 — écriture d’une ligne', () {
    test('appended, replaced, removed', () {
      expect(
        withSidesTag('1 Valki, God of Lies', TwoSidedPrint.front),
        '1 Valki, God of Lies [côtés: avant]',
      );
      expect(
        withSidesTag('1 Valki [sides: front] [fr]  ', TwoSidedPrint.back),
        '1 Valki [fr] [côtés: arrière]  ',
      );
      expect(
        withSidesTag('1 Valki (KHM) 114 [fr] [côtés: avant]', null),
        '1 Valki (KHM) 114 [fr]',
      );
    });

    test('a line that already says it is left as written', () {
      const written = '1 Valki  [ SIDES : front ]';
      expect(withSidesTag(written, TwoSidedPrint.front), written);
      expect(withSidesTag('1 Valki', null), '1 Valki');
    });

    test('an unknown value is replaced by a choice', () {
      expect(
        withSidesTag('1 Valki [côtés: haut]', TwoSidedPrint.both),
        '1 Valki [côtés: les deux]',
      );
    });
  });
}
