import 'package:http/http.dart' as http;

import '../features/forge/data/image_edge_sampler.dart';
import '../features/forge/data/scryfall_throttle.dart';
import '../features/forge/data/web/virtual_files.dart';
import '../features/forge/data/yugioh/http_yugipedia_gateway.dart';
import '../features/forge/data/yugioh/yugioh_game.dart';
import '../features/forge/data/yugioh/yugipedia_images.dart';
import '../features/forge/domain/game/game.dart';
import '../features/forge/presentation/widgets/card_tile.dart'
    show thumbnailHosts;
import 'kept_thumbnail.dart';

/// Ce que la racine web monte pour Yu-Gi-Oh! (FT-118 AC-10).
class YugiohWebWiring {
  const YugiohWebWiring({required this.game, required this.images});

  /// Le jeu, à inscrire au `GameCatalog`.
  final Game Function() game;

  /// Les images de la visite : à passer au cache d'images de la forge.
  final YugipediaImages images;
}

/// Yu-Gi-Oh! sur le web : Yugipedia pour les cartes et les images, avec un
/// seul cadenceur (une requête toutes les 1 100 ms, API et images). Les
/// vignettes de son hôte d'images sont inscrites ici : elles lisent le
/// cache de la visite, jamais l'URL.
YugiohWebWiring wireYugiohWeb({
  required http.Client client,
  required VirtualFiles files,
}) {
  final throttle = ScryfallThrottle(minInterval: HttpYugipediaGateway.interval);
  final images = YugipediaImages(
    files: files,
    client: client,
    throttle: throttle,
  );
  thumbnailHosts[YugipediaImages.host] = keptThumbnail(images.bytes);
  return YugiohWebWiring(
    game: () => yugiohWebGame(
      gateway: HttpYugipediaGateway(client: client, throttle: throttle),
      edges: ImageEdgeSampler(
        read: (path) async => files.read(path),
        palette: yugiohWebBorders,
      ),
    ),
    images: images,
  );
}
