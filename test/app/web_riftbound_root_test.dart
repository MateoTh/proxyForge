import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/app/web_composition_root.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../support/web_fakes.dart';

/// FT-119 AC-9 : la racine web inscrit Riftbound, sur les images DotGG et le
/// catalogue embarqué, sans aucune requête de données.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AC-9 - The web root registers Riftbound on DotGG images', () async {
    final requests = <Uri>[];
    final root = await buildWebForgeCubit(
      browser: fakeBindings(),
      client: MockClient((r) async {
        requests.add(r.url);
        return http.Response('offline', 503);
      }),
    );
    addTearDown(root.cubit.close);
    await root.cubit.start();

    expect(root.cubit.games, contains(GameId.riftbound));
    // Magic et Pokémon restent inscrits, dans l'ordre du sélecteur.
    expect(root.cubit.games.take(2), [GameId.magic, GameId.pokemon]);

    root.cubit.selectGame(GameId.riftbound);
    final game = root.cubit.game;
    expect(game.id, GameId.riftbound);
    expect(game.sourceName, 'DotGG');
    expect(game.sourceHost, 'static.dotgg.gg');

    // Le catalogue vient du bundle : la résolution ne passe pas par le réseau.
    const entry = DeckEntry(qty: 1, name: 'Volibear, Relentless Storm');
    final result = await game.resolver.resolve([entry]);
    expect(
      result.resolved[entry.key]!.faces.single.imageUrl,
      Uri.parse('https://static.dotgg.gg/riftbound/cards/OGN-249.webp'),
    );
    expect(requests, isEmpty);
  });
}
