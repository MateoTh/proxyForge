import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/edge_color_sampler.dart';
import 'pokemon_decklist_parser.dart';
import 'tcgdex_gateway.dart';
import 'tcgdex_source.dart';

/// Pokémon (FT-112) : l'export Pokémon TCG Live, TCGdex pour les cartes, les
/// impressions et les langues (une même source, un même débit) ; ni jetons,
/// ni zone d'illustration (upscale de la carte entière), ni autre source
/// d'images. La couleur du fond perdu est lue sur l'image par [edges].
Game pokemonGame({required TcgdexGateway gateway, EdgeColorSampler? edges}) {
  final source = TcgdexSource(gateway: gateway);
  return Game(
    id: GameId.pokemon,
    sourceName: 'TCGdex',
    sourceHost: 'api.tcgdex.net',
    format: CardFormat.pokemon,
    parser: const PokemonDecklistParser(),
    resolver: source,
    printings: source,
    localizer: source,
    languages: TcgdexSource.languages,
    cacheNamespace: 'tcgdex',
    edgeSampler: edges,
  );
}
