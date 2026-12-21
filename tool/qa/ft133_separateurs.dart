// FT-133 — banc de démonstration : relit des decklists réelles dont les
// retours à la ligne sont remplacés par U+2028 et U+2029 (en alternance,
// comme un collage depuis une page web), et compare à la lecture d'origine.
//
//   dart run tool/qa/ft133_separateurs.dart [--write]
//
// `--write` écrit aussi refs/decklist-unicode/deck-test-separateurs.txt,
// à coller dans l'app.
import 'dart:io';

import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';

String paste(String text) {
  var i = 0;
  return text.replaceAllMapped(
    RegExp(r'\r\n|\r|\n'),
    (m) => (i++).isEven ? '\u2028' : '\u2029',
  );
}

void main(List<String> args) {
  const decks = <(String, DeckParser, String)>[
    ('Magic', DecklistParser(), 'refs/proxyforge/deck-test.txt'),
    (
      'Pokémon',
      PokemonDecklistParser(),
      'test/fixtures/pokemon/limitless_32026.txt',
    ),
    (
      'Lorcana',
      LorcanaDecklistParser(),
      'test/fixtures/lorcana/dreamborn_sonic_boom.txt',
    ),
    (
      'Yu-Gi-Oh! (liste)',
      YugiohDeckParser(),
      'test/fixtures/yugioh/ycs_santiago_748906.txt',
    ),
    (
      'Yu-Gi-Oh! (.ydk)',
      YugiohDeckParser(),
      'test/fixtures/yugioh/ycs_santiago_748906.ydk',
    ),
    (
      'Riftbound',
      RiftboundDecklistParser(),
      'test/fixtures/riftbound/piltover_akali_sideboard.txt',
    ),
  ];
  String cell(DeckParser parser, String text) {
    final r = parser.parse(text);
    final cards = r.entries.fold<int>(0, (n, e) => n + e.qty);
    return '${r.entries.length} lignes, $cards cartes, '
        '${r.unrecognized.length} non reconnue(s)';
  }

  for (final (game, parser, path) in decks) {
    final text = File(path).readAsStringSync();
    final pasted = paste(text);
    final seps = RegExp('[\u2028\u2029]').allMatches(pasted).length;
    stdout
      ..writeln('$game — $path ($seps séparateurs)')
      ..writeln('  retours à la ligne : ${cell(parser, text)}')
      ..writeln('  U+2028 / U+2029    : ${cell(parser, pasted)}');
  }
  if (args.contains('--write')) {
    final out = File('refs/decklist-unicode/deck-test-separateurs.txt')
      ..createSync(recursive: true);
    out.writeAsStringSync(
      paste(File('refs/proxyforge/deck-test.txt').readAsStringSync()),
    );
    stdout.writeln('écrit : ${out.path}');
  }
}
