import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/kept_thumbnail.dart';
import 'package:proxyforge/app/web_composition_root.dart';
import 'package:proxyforge/app/web_thumbnail.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';

import '../support/web_fakes.dart';
import '../support/yugipedia_fixtures.dart';

/// FT-118 AC-10 : la racine web inscrit Yu-Gi-Oh! sur Yugipedia, et les
/// vignettes de `img.yugipedia.com` viennent du cache de la visite.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final image = Uri.parse(
    'https://img.yugipedia.com/6/66/AshBlossomJoyousSpring-LAVD-EN-C-1E.png',
  );

  tearDown(thumbnailHosts.clear);

  test('the web root registers Yu-Gi-Oh!, on Yugipedia', () async {
    final wiki = FixtureYugipedia();
    final root = await buildWebForgeCubit(
      browser: fakeBindings(),
      client: wiki.client,
    );
    addTearDown(root.cubit.close);
    await root.cubit.start();
    // D'autres jeux sont inscrits aussi (FT-116, FT-119).
    expect(root.cubit.games.take(2), [GameId.magic, GameId.pokemon]);
    expect(root.cubit.games, contains(GameId.yugioh));
    root.cubit.selectGame(GameId.yugioh);
    final game = root.cubit.game;
    expect(game.sourceName, 'Yugipedia');
    expect(game.sourceHost, 'yugipedia.com');
    expect(game.cacheNamespace, 'yugipedia');
    expect(game.parser, const YugiohDeckParser(yugipedia: true));
    expect(game.edgeSampler, isNotNull);
    expect(wiki.requests, isEmpty, reason: 'nothing is asked at start');
  });

  test(
    'thumbnails of Yugipedia are read from the cache of the visit',
    () async {
      final wiki = FixtureYugipedia();
      final root = await buildWebForgeCubit(
        browser: fakeBindings(),
        client: wiki.client,
      );
      addTearDown(root.cubit.close);
      final thumbnail = webThumbnail(root.files);
      final provider = thumbnail(image);
      expect(provider, isA<KeptImage>());
      expect(thumbnail(image), provider);
      expect(
        thumbnail(Uri.parse('https://cards.scryfall.io/a.jpg')),
        isA<NetworkImage>(),
      );
      final kept = provider as KeptImage;
      expect(await kept.load(image), wiki.image);
      expect(await kept.load(image), wiki.image);
      expect(wiki.images, [image], reason: 'one download per visit');
    },
  );
}
