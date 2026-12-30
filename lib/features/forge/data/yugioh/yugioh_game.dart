import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/card_search.dart';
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
Game yugiohGame({
  required YugiohGateway gateway,
  String sourceName = 'YGOPRODeck',
  String sourceHost = HttpYgoprodeckGateway.host,
  String cacheNamespace = 'ygoprodeck',
  YugiohDeckParser parser = const YugiohDeckParser(),
  CardSearch? search,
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
    search: search,
    cacheNamespace: cacheNamespace,
  );
}

/// Yu-Gi-Oh! sur le web (FT-118 AC-10) : Yugipedia, la seule source dont le
/// navigateur peut lire les images. Un passcode y désigne la carte et
/// `art:<page>.<n>` son artwork.
Game yugiohWebGame({required YugiohGateway gateway, CardSearch? search}) =>
    yugiohGame(
      gateway: gateway,
      search: search,
      sourceName: 'Yugipedia',
      sourceHost: HttpYugipediaGateway.host,
      cacheNamespace: 'yugipedia',
      parser: const YugiohDeckParser(yugipedia: true),
    );
