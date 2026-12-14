import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/game_presentation.dart';
import 'package:proxyforge/features/forge/presentation/games/yugioh.dart';

/// FT-118 AC-7 : ce que la présentation sait de Yu-Gi-Oh! (desktop, mobile).
void main() {
  const copy = yugiohCopy;

  test('the registry serves the YGOPRODeck presentation off the web', () {
    expect(gameCopy(GameId.yugioh), same(yugiohCopy));
    expect(showcaseFor(GameId.yugioh), same(yugiohShowcase));
  });

  test('name and source', () {
    expect(copy.name, 'Yu-Gi-Oh!');
    expect(copy.source, 'YGOPRODeck');
    expect(copy.imageSource, isNull);
    expect(copy.onlySource, 'seul YGOPRODeck est contacté.');
    expect(copy.notFoundTitle, 'Introuvables sur YGOPRODeck');
  });

  test('help of the field, long and short', () {
    expect(
      copy.placeholder,
      '3 Ash Blossom & Joyous Spring\n1 Accesscode Talker\n…\n'
      'Une carte par ligne : quantité et nom. Un fichier .ydk ou un lien '
      'ydke:// se colle tel quel.',
    );
    expect(
      copy.placeholderShort,
      '3 Ash Blossom & Joyous Spring\n1 Accesscode Talker\n…\n'
      'Une carte par ligne, ou un .ydk.',
    );
    expect(copy.lineExample, '3 Ash Blossom & Joyous Spring');
  });

  test('the dropped file is a .ydk; other games keep .txt', () {
    expect(copy.dropExtension, '.ydk');
    expect(GameCopy.magic.dropExtension, '.txt');
    expect(GameCopy.pokemon.dropExtension, '.txt');
  });

  test('legal notice', () {
    expect(
      copy.trademark,
      'Yu-Gi-Oh! est une marque de Konami Digital Entertainment et de '
      'Shueisha ; © Studio Dice/SHUEISHA, TV TOKYO, KONAMI. proxyforge n\'y '
      'est pas affilié.',
    );
    expect(copy.mentionShort, contains('Images et données : YGOPRODeck.'));
  });

  test('the example deck is read whole by the parser: 18 cards', () {
    expect(
      copy.exampleDecklist,
      '== MONSTER CARDS (16 cards) ==\n'
      '3 Elfnote Lucina\n'
      '3 Ash Blossom & Joyous Spring\n'
      '3 Ghost Ogre & Snow Rabbit\n'
      '3 Effect Veiler\n'
      '3 Mulcharmy Fuwalos\n'
      '1 Droll & Lock Bird\n'
      '== EXTRA DECK (2 cards) ==\n'
      '1 Accesscode Talker\n'
      '1 S:P Little Knight',
    );
    final r = const YugiohDeckParser().parse(copy.exampleDecklist);
    expect(r.unrecognized, isEmpty);
    expect(r.entries.fold(0, (n, e) => n + e.qty), 18);
  });

  test('the example sheet: the eight cards, kept thumbnails', () {
    expect(yugiohShowcase.map((c) => c.name), [
      'Elfnote Lucina',
      'Ash Blossom & Joyous Spring',
      'Ghost Ogre & Snow Rabbit',
      'Effect Veiler',
      'Mulcharmy Fuwalos',
      'Droll & Lock Bird',
      'Accesscode Talker',
      'S:P Little Knight',
    ]);
    expect(yugiohShowcase.map((c) => '${c.image}'), [
      for (final p in [
        '13597785',
        '14558127',
        '59438931',
        '97268402',
        '42141493',
        '94145022',
        '86066372',
        '29301450',
      ])
        'https://images.ygoprodeck.com/images/cards_small/$p.jpg',
    ]);
  });

  group('FT-118 AC-10 on the web', () {
    test('the source shown is Yugipedia', () {
      const web = yugiohWebCopy;
      expect(web.name, 'Yu-Gi-Oh!');
      expect(web.source, 'Yugipedia');
      expect(web.onlySource, 'seul Yugipedia est contacté.');
      expect(web.mentionShort, contains('Images et données : Yugipedia.'));
      expect(web.notFoundTitle, 'Introuvables sur Yugipedia');
    });

    test('same help, example, legal notice and dropped file', () {
      const web = yugiohWebCopy;
      expect(web.placeholder, copy.placeholder);
      expect(web.placeholderShort, copy.placeholderShort);
      expect(web.exampleDecklist, copy.exampleDecklist);
      expect(web.trademark, copy.trademark);
      expect(web.dropExtension, '.ydk');
    });

    // FT-127 (pivot de FT-118 AC-10) : la planche web n'est plus vide.
    test('FT-127 AC-1 - the example sheet: 300 px thumbnails of Yugipedia', () {
      final web = yugiohPresentationFor(web: true);
      expect(web.copy, same(yugiohWebCopy));
      expect(
        web.showcase.map((c) => c.name),
        yugiohShowcase.map((c) => c.name),
      );
      expect(web.showcase.map((c) => '${c.image}'), [
        for (final f in [
          '4/43/ElfnoteLucina-MAMS-EN-UR-1E.png',
          '6/66/AshBlossomJoyousSpring-LAVD-EN-C-1E.png',
          '0/0f/GhostOgreSnowRabbit-RA05-EN-UR-1E.png',
          'e/eb/EffectVeiler-LAVD-EN-C-1E.png',
          '1/1f/MulcharmyFuwalos-LAVD-EN-C-1E.png',
          'b/b0/DrollLockBird-LAVD-EN-C-1E.png',
          '2/23/AccesscodeTalker-LAVD-EN-UR-1E.png',
          'e/e6/SPLittleKnight-MAMO-EN-UR-1E.png',
        ])
          'https://img.yugipedia.com/thumb/$f/300px-${f.split('/').last}',
      ]);
      expect(web.showcase, same(yugiohWebShowcase));
    });

    test('FT-127 AC-4 - desktop and mobile keep YGOPRODeck', () {
      expect(yugiohPresentationFor(web: false).copy, same(yugiohCopy));
      expect(yugiohPresentationFor(web: false).showcase, same(yugiohShowcase));
    });
  });

  test('the official back is the one of the socle', () {
    expect(
      BackPreset.classic.assetFor(GameId.yugioh),
      'assets/backs/yugioh.jpg',
    );
  });

  test('images.ygoprodeck.com is written only where images are kept', () {
    final offenders = [
      for (final f
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart')))
        if (f.readAsStringSync().contains('images.ygoprodeck.com') &&
            !f.path.contains('/data/yugioh/') &&
            !f.path.endsWith('/presentation/games/yugioh.dart'))
          f.path,
    ];
    expect(offenders, isEmpty);
  });

  test(
    'no image is loaded from the network outside the thumbnail providers',
    () {
      final offenders = [
        for (final f
            in Directory('lib')
                .listSync(recursive: true)
                .whereType<File>()
                .where((f) => f.path.endsWith('.dart')))
          if (RegExp(r'NetworkImage\(|Image\.network\(')
                  .hasMatch(f.readAsStringSync()) &&
              !f.path.endsWith('/widgets/card_tile.dart') &&
              !f.path.endsWith('/app/web_thumbnail.dart'))
            f.path,
      ];
      expect(offenders, isEmpty);
    },
  );
}
