import 'package:flutter/services.dart' show AssetBundle;

import '../../domain/game/card_format.dart';
import '../../domain/game/game.dart';
import '../../domain/game/game_id.dart';
import '../../domain/ports/edge_color_sampler.dart';
import 'riftbound_catalog.dart';
import 'riftbound_decklist_parser.dart';
import 'riftbound_images.dart';
import 'riftbound_source.dart';

/// Riftbound (FT-119) : l'export « Text list » de Piltover Archive, le
/// catalogue embarqué pour les cartes et leurs impressions (aucun service de
/// données), les images de [images] ; ni jetons, ni zone d'illustration
/// (upscale de la carte entière), ni autre langue que l'anglais, ni dos
/// « Officiel ». La couleur du fond perdu est lue sur l'image par [edges].
Game riftboundGame({
  required Future<RiftboundCatalog> Function() catalog,
  RiftboundImages images = RiftboundImages.riot,
  EdgeColorSampler? edges,
}) {
  final source = RiftboundSource(catalog: catalog, images: images);
  return Game(
    id: GameId.riftbound,
    sourceName: images.sourceName,
    sourceHost: images.sourceHost,
    format: CardFormat.riftbound,
    parser: const RiftboundDecklistParser(),
    resolver: source,
    printings: source,
    cacheNamespace: 'riftbound',
    edgeSampler: edges,
  );
}

/// Lit le catalogue embarqué (`assets/riftbound/catalog.json`).
Future<RiftboundCatalog> loadRiftboundCatalog(AssetBundle bundle) async =>
    RiftboundCatalog.parse(await bundle.loadString(riftboundCatalogAsset));

/// Vrai dans une build compilée avec `--dart-define=PROXYFORGE_STORE=true` :
/// une build destinée à un store (App Store, Google Play).
const bool proxyforgeStoreBuild = bool.fromEnvironment('PROXYFORGE_STORE');

/// L'inscription de Riftbound au `GameCatalog` de la racine mobile : rien
/// dans une build destinée à un store ([storeBuild]). Riot interdit son
/// contenu dans une app publiée sur un store sans licence écrite (« Legal
/// Jibber Jabber ») ; l'app installée à la main n'est pas concernée.
Map<GameId, Game Function()> riftboundRegistration({
  required bool storeBuild,
  required Game Function() build,
}) => storeBuild ? const {} : {GameId.riftbound: build};
