import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/edge_color_sampler.dart';
import 'http_ygoprodeck_gateway.dart';
import 'yugioh_deck_parser.dart';
import 'yugioh_gateway.dart';
import 'yugioh_source.dart';

/// Yu-Gi-Oh! (FT-118) : `.ydk`, `ydke://` et listes texte ; une source de
/// cartes derrière [gateway] (YGOPRODeck sur desktop et mobile, Yugipedia
/// sur le web) pour la résolution et les autres artworks. Carte de
/// 59 × 86 mm. Ni jetons (l'utilisateur écrit `4 Sheep Token`), ni zone
/// d'illustration (upscale de la carte entière), ni localisateur : images
/// en anglais seulement.
///
/// Le fond perdu est le gris-bleu du cadre, posé par le mapper ; [edges]
/// (web) le relit sur l'image, les scans de Yugipedia étant plus sombres.
Game yugiohGame({
  required YugiohGateway gateway,
  String sourceName = 'YGOPRODeck',
  String sourceHost = HttpYgoprodeckGateway.host,
  String cacheNamespace = 'ygoprodeck',
  EdgeColorSampler? edges,
}) {
  final source = YugiohSource(gateway: gateway);
  return Game(
    id: GameId.yugioh,
    sourceName: sourceName,
    sourceHost: sourceHost,
    format: CardFormat.yugioh,
    parser: const YugiohDeckParser(),
    resolver: source,
    printings: source,
    cacheNamespace: cacheNamespace,
    edgeSampler: edges,
  );
}
