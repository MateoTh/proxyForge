import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../features/forge/data/yugioh/http_ygoprodeck_gateway.dart';
import '../features/forge/data/yugioh/kept_image_store.dart';
import '../features/forge/data/yugioh/ygoprodeck_card_search.dart';
import '../features/forge/data/yugioh/yugioh_game.dart';
import '../features/forge/domain/game/game.dart';
import '../features/forge/presentation/widgets/card_tile.dart'
    show thumbnailHosts;
import 'kept_thumbnail.dart';

/// Ce que les racines desktop et mobile montent pour Yu-Gi-Oh! (FT-118).
class YugiohWiring {
  const YugiohWiring({required this.game, required this.store});

  /// Le jeu, à inscrire au `GameCatalog`.
  final Game Function() game;

  /// Le magasin des images de YGOPRODeck : à passer au cache d'images de la
  /// forge et à l'inspecteur de cache (« Vider le cache »).
  final KeptImageStore store;
}

/// Yu-Gi-Oh! sur desktop et mobile : YGOPRODeck pour les cartes, et un seul
/// magasin disque (`<cache>/ygoprodeck/`) pour toutes ses images. Les
/// vignettes de cet hôte sont inscrites ici : l'Aperçu, la vue grande carte
/// et la planche d'exemple lisent le magasin, jamais le réseau.
YugiohWiring wireYugioh({
  required http.Client client,
  required String cacheRoot,
}) {
  final store = KeptImageStore(
    directory: Directory(p.join(cacheRoot, 'ygoprodeck')),
    client: client,
  );
  thumbnailHosts[KeptImageStore.host] = keptThumbnail(store.bytes);
  return YugiohWiring(
    game: () => yugiohGame(
      gateway: HttpYgoprodeckGateway(client: client),
      search: YgoprodeckCardSearch(client: client),
    ),
    store: store,
  );
}
