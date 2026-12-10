import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/edge_color_sampler.dart';
import '../../domain/models/border_color.dart';
import 'http_ygoprodeck_gateway.dart';
import 'http_yugipedia_gateway.dart';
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
  YugiohDeckParser parser = const YugiohDeckParser(),
  EdgeColorSampler? edges,
}) {
  final source = YugiohSource(gateway: gateway);
  return Game(
    id: GameId.yugioh,
    sourceName: sourceName,
    sourceHost: sourceHost,
    format: CardFormat.yugioh,
    parser: parser,
    resolver: source,
    printings: source,
    cacheNamespace: cacheNamespace,
    edgeSampler: edges,
  );
}

/// Les couleurs entre lesquelles vote le fond perdu sur le web : le noir des
/// scans sombres, ou le gris-bleu du cadre.
const List<BorderColor> yugiohWebBorders = [
  BorderColor.black,
  BorderColor.slate,
];

/// Yu-Gi-Oh! sur le web (FT-118 AC-10) : Yugipedia, la seule source dont le
/// navigateur peut lire les images. Un passcode y désigne la carte et
/// `art:<page>.<n>` son artwork ; [edges] lit le fond perdu sur chaque
/// image (un vote entre [yugiohWebBorders]).
Game yugiohWebGame({required YugiohGateway gateway, EdgeColorSampler? edges}) =>
    yugiohGame(
      gateway: gateway,
      sourceName: 'Yugipedia',
      sourceHost: HttpYugipediaGateway.host,
      cacheNamespace: 'yugipedia',
      parser: const YugiohDeckParser(yugipedia: true),
      edges: edges,
    );
