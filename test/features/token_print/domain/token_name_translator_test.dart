import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/token_name_translator.dart';

/// FT-075 AC-1 : noms de jetons français → mots anglais.
void main() {
  const translator = TokenNameTranslator({
    'tresor': 'treasure',
    'gobelin': 'goblin',
    'guerrier': 'warrior',
    'elfe': 'elf',
    'chauve-souris': 'bat',
    'peuple fee': 'faerie',
  });

  group('FT-075 AC-1 — traduction', () {
    final cases = <String, List<String>?>{
      'Trésor': ['treasure'],
      'TRÉSOR': ['treasure'],
      '  tresor ': ['treasure'],
      'guerrier elfe': ['warrior', 'elf'],
      'Elfe Guerrier': ['elf', 'warrior'],
      'chauve-souris': ['bat'],
      'Peuple fée': ['faerie'],
      'gobelin treasure': ['goblin', 'treasure'],
      'goblin': null,
      'marit lage': null,
      '': null,
    };
    cases.forEach((query, words) {
      test('AC-1 - "$query" → $words', () {
        expect(translator.translate(query), words);
      });
    });

    test('AC-1 - empty dictionary translates nothing', () {
      expect(const TokenNameTranslator({}).translate('trésor'), isNull);
    });
  });

  group('FT-075 AC-3 — dictionnaire livré', () {
    test('AC-3 - the shipped asset knows the usual tokens', () {
      final json = jsonDecode(
        File('assets/token_names_fr.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final t = TokenNameTranslator.fromJson(json);

      expect(t.translate('Trésor'), ['treasure']);
      expect(t.translate('gobelin'), ['goblin']);
      expect(t.translate('Saprobionte'), ['saproling']);
      expect(t.translate('indice'), ['clue']);
      expect(t.translate('nourriture'), ['food']);
      expect(t.translate('guerrier elfe'), ['warrior', 'elf']);
    });

    test('AC-3 - unreadable JSON gives an empty dictionary', () {
      expect(TokenNameTranslator.fromJson(const {'terms': 3}).isEmpty, isTrue);
      expect(TokenNameTranslator.fromJson(const {}).isEmpty, isTrue);
    });
  });
}
