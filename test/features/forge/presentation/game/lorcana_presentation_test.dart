import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/app/web_composition_root.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/game_presentation.dart';
import 'package:proxyforge/features/forge/presentation/games/lorcana.dart';

import '../../../../support/web_fakes.dart';

/// FT-116 AC-9 : les textes de Lorcana, sa planche d'exemple, et son
/// inscription aux trois racines.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const example =
      '4 Tipo - Growing Son\n'
      '4 Tinker Bell - Giant Fairy\n'
      '4 Ariel - Sonic Warrior\n'
      '2 Cogsworth - Grandfather Clock\n'
      '2 Hades - Infernal Schemer\n'
      '4 Sail the Azurite Sea\n'
      '3 Strength of a Raging Fire\n'
      '2 Grab Your Sword';
  const trademark =
      'Disney Lorcana est une marque de Disney, éditée par Ravensburger ; '
      "proxyforge n'y est ni affilié ni approuvé.";

  group('FT-116 AC-9 copy', () {
    final desktop = lorcanaCopyFor(web: false);
    final web = lorcanaCopyFor(web: true);

    test('desktop and mobile: LorcanaJSON and Ravensburger', () {
      expect(desktop.name, 'Lorcana');
      expect(desktop.source, 'LorcanaJSON');
      expect(desktop.imageSource, 'Ravensburger');
      expect(
        desktop.onlySource,
        'seuls LorcanaJSON et Ravensburger sont contactés.',
      );
      expect(desktop.credit, 'Données : LorcanaJSON. Images : Ravensburger.');
      expect(
        desktop.mentionShort,
        'Proxies, à ne pas vendre comme cartes authentiques. Données : '
        'LorcanaJSON. Images : '
        'Ravensburger. $trademark',
      );
      expect(desktop.resolveStep, 'Résolution LorcanaJSON');
      expect(desktop.notFoundTitle, 'Introuvables sur LorcanaJSON');
      expect(desktop.revertLabel, 'Revenir à LorcanaJSON');
    });

    test('web: dreamborn.ink alone', () {
      expect(web.name, 'Lorcana');
      expect(web.source, 'dreamborn.ink');
      expect(web.imageSource, isNull);
      expect(web.onlySource, 'seul dreamborn.ink est contacté.');
      expect(web.credit, 'Images et données : dreamborn.ink.');
      expect(web.trademark, trademark);
    });

    test('the same field help, example and legal line on both', () {
      for (final copy in [desktop, web]) {
        expect(copy.exampleLines, '4 Elsa - Snow Queen\n4 Let It Go');
        expect(
          copy.formatHelp,
          'Une carte par ligne : quantité, nom et version. L’export de '
          'dreamborn.ink se colle tel quel.',
        );
        expect(copy.formatHelpShort, 'Une carte par ligne.');
        expect(copy.lineExample, '4 Elsa - Snow Queen');
        expect(copy.trademark, trademark);
        expect(copy.exampleDecklist, example);
        expect(copy.dropExtension, '.txt');
      }
    });

    test('the registry gives the copy of the platform', () {
      expect(gameCopy(GameId.lorcana).source, 'LorcanaJSON');
      expect(
        gamePresentation(GameId.lorcana).showcase,
        lorcanaShowcaseFor(web: false),
      );
    });

    test('Magic and Pokémon texts are those of before', () {
      expect(GameCopy.magic.onlySource, 'seul Scryfall est contacté.');
      expect(GameCopy.magic.credit, 'Images et données : Scryfall.');
      expect(GameCopy.pokemon.onlySource, 'seul TCGdex est contacté.');
      expect(GameCopy.pokemon.credit, 'Images et données : TCGdex.');
    });

    test('every line of the example deck is recognized: 25 cards', () {
      final draft = decklistDraft(
        example,
        parser: const LorcanaDecklistParser(),
      );
      expect(draft.unrecognized, isEmpty);
      expect(draft.cardCount, 25);
      expect(
        const LorcanaDecklistParser()
            .parse(lorcanaCopyFor(web: true).exampleLines)
            .unrecognized,
        isEmpty,
      );
    });
  });

  group('FT-116 AC-9 showcase', () {
    const names = [
      'Tipo - Growing Son',
      'Tipo - Growing Son',
      'Tinker Bell - Giant Fairy',
      'Tinker Bell - Giant Fairy',
      'Ariel - Sonic Warrior',
      'Ariel - Sonic Warrior',
      'Cogsworth - Grandfather Clock',
      'Hades - Infernal Schemer',
      'Sail the Azurite Sea',
    ];

    test('nine cards, the first of the example, from Ravensburger', () {
      final sheet = lorcanaShowcaseFor(web: false);
      expect(sheet.map((c) => c.name), names);
      expect(sheet.map((c) => c.image.host).toSet(), {
        'api.lorcana.ravensburger.com',
      });
      expect(sheet.every((c) => c.image.scheme == 'https'), isTrue);
      expect(sheet.first.image.path, startsWith('/images/en/set5/157_'));
    });

    test('on the web, the same cards from cdn.dreamborn.ink', () {
      final sheet = lorcanaShowcaseFor(web: true);
      expect(sheet.map((c) => c.name), names);
      expect(sheet.map((c) => c.image.host).toSet(), {'cdn.dreamborn.ink'});
      expect(sheet.map((c) => c.image.path).toSet(), {
        '/images/en/cards/005-157',
        '/images/en/cards/009-188',
        '/images/en/cards/009-195',
        '/images/en/cards/002-142',
        '/images/en/cards/009-151',
        '/images/en/cards/006-163',
      });
    });
  });

  group('FT-116 AC-9 registration', () {
    test('the web root registers Lorcana, third, on dreamborn.ink', () async {
      final root = await buildWebForgeCubit(
        browser: fakeBindings(),
        client: MockClient((_) async => http.Response('offline', 503)),
      );
      addTearDown(root.cubit.close);
      await root.cubit.start();
      // D'autres jeux suivent Lorcana (FT-117 à FT-119).
      expect(root.cubit.games.take(3), [
        GameId.magic,
        GameId.pokemon,
        GameId.lorcana,
      ]);
      root.cubit.selectGame(GameId.lorcana);
      expect(root.cubit.game.id, GameId.lorcana);
      expect(root.cubit.game.sourceName, 'dreamborn.ink');
      expect(root.cubit.game.sourceHost, 'dreamborn.ink');
    });

    test('one gateway per platform, never the other one', () {
      String source(String name) => File('lib/app/$name').readAsStringSync();
      for (final io in [
        'composition_root.dart',
        'mobile_composition_root.dart',
      ]) {
        expect(source(io), contains('GameId.lorcana: () => lorcanaGame('));
        expect(source(io), contains('LorcanaJsonGateway('), reason: io);
        expect(source(io), isNot(contains('dreamborn')), reason: io);
      }
      final web = source('web_composition_root.dart');
      expect(web, contains('GameId.lorcana: () => lorcanaGame('));
      expect(web, contains('DreambornGateway('));
      expect(web, isNot(contains('lorcanajson')));
    });

    test('the index is kept outside the image cache', () {
      for (final io in [
        'composition_root.dart',
        'mobile_composition_root.dart',
      ]) {
        final source = File('lib/app/$io').readAsStringSync();
        expect(
          source,
          contains("Directory(p.join(support.path, 'lorcana'))"),
          reason: io,
        );
      }
    });

    test('no « Officiel » back for Lorcana', () {
      expect(BackPreset.classic.availableFor(GameId.lorcana), isFalse);
      expect(BackPreset.classic.assetFor(GameId.lorcana), isNull);
    });
  });
}
