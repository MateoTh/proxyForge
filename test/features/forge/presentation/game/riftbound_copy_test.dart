import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_source.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/games/riftbound.dart';

import '../../../../support/riftbound_fixtures.dart';

/// FT-119 AC-8 : les textes de Riftbound et la mention légale de Riot.
void main() {
  final copy = gameCopy(GameId.riftbound);

  group('FT-119 AC-8 texts', () {
    test('name and source', () {
      expect(copy.name, 'Riftbound');
      expect(copy.source, 'Riot Games');
      expect(copy.imageSource, isNull);
      expect(copy.credit, 'Images et données : Riot Games.');
      expect(copy.resolveStep, 'Résolution Riot Games');
      expect(copy.notFoundTitle, 'Introuvables sur Riot Games');
    });

    test('help of the decklist field, long and short', () {
      expect(
        copy.formatHelp,
        'Une carte par ligne : quantité et nom. L’export « Text list » de '
        'Piltover Archive se colle tel quel.',
      );
      expect(copy.formatHelpShort, 'Une carte par ligne.');
      expect(
        copy.exampleLines,
        '1 Volibear, Relentless Storm\n3 Vi, Destructive',
      );
      expect(copy.lineExample, '3 Vi, Destructive');
      expect(copy.dropExtension, '.txt');
      expect(copy.languageNote, isNull);
    });

    test('the example lines are well-formed Riftbound lines', () {
      const parser = RiftboundDecklistParser();
      for (final line in [...copy.exampleLines.split('\n'), copy.lineExample]) {
        expect(parser.parseLine(line), isNotNull, reason: line);
      }
    });

    test('the example deck is the extract of the Volibear deck', () async {
      expect(
        copy.exampleDecklist,
        'Legend:\n1 Volibear, Relentless Storm\n\n'
        'Champion:\n1 Volibear, Furious\n\n'
        'MainDeck:\n3 Blazing Scorcher\n3 Vi, Destructive\n\n'
        'Battlefields:\n1 Obelisk of Power\n\n'
        'Runes:\n8 Body Rune\n4 Fury Rune',
      );
      final parsed = const RiftboundDecklistParser().parse(
        copy.exampleDecklist,
      );
      expect(parsed.unrecognized, isEmpty);
      expect(parsed.entries.fold(0, (sum, e) => sum + e.qty), 21);
      // Chaque carte est dans le vrai catalogue embarqué.
      final source = RiftboundSource(
        catalog: () async => realRiftboundCatalog(),
      );
      final result = await source.resolve(parsed.entries);
      expect(result.notFound, isEmpty);
      expect(
        [
          for (final e in parsed.entries)
            '${result.resolved[e.key]!.set}-${result.resolved[e.key]!.number}',
        ],
        [
          'ogn-249',
          'ogn-041',
          'ogn-001',
          'ogn-036',
          'ogn-284',
          'ogn-126',
          'ogn-007',
        ],
      );
    });
  });

  group('FT-119 AC-8 legal notice', () {
    // La formule de la politique « Legal Jibber Jabber » (§ 6), recopiée ici
    // caractère pour caractère : ce test ne lit pas la constante de l'app.
    const formula =
        "proxyforge was created under Riot Games' \"Legal Jibber Jabber\" "
        'policy using assets owned by Riot Games. Riot Games does not endorse '
        'or sponsor this project.';

    test('the Riot formula, word for word, in English', () {
      expect(riftboundLegalNotice, formula);
      expect(copy.trademark, formula);
    });

    test('it ends both mentions, after the credit', () {
      expect(
        copy.mentionLong,
        endsWith('Images et données : Riot Games. $formula'),
      );
      expect(
        copy.mentionShort,
        endsWith('Images et données : Riot Games. $formula'),
      );
    });
  });

  group('FT-119 AC-8 no Riot logo or brand visual', () {
    test('no asset of the repository is named after Riftbound or Riot', () {
      final branded = [
        for (final root in ['assets', 'web'])
          for (final f in Directory(root).listSync(recursive: true))
            if (f is File &&
                f.path != riftboundCatalogAsset &&
                RegExp('riftbound|riot', caseSensitive: false).hasMatch(f.path))
              f.path,
      ];
      expect(branded, isEmpty);
    });

    test('the only Riftbound asset is the catalogue, a JSON without image', () {
      final files = Directory('assets/riftbound').listSync();
      expect(files.map((f) => f.path), [riftboundCatalogAsset]);
      final catalog = realRiftboundCatalog();
      expect(catalog.cards, isNotEmpty);
    });

    test('the catalogue asset is declared in pubspec.yaml', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('    - $riftboundCatalogAsset\n'),
      );
    });
  });
}
