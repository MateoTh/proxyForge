import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../features/forge/data/mpc/http_mpc_catalog.dart';
import '../features/forge/data/mpc/mpc_image_store.dart';
import '../features/forge/domain/game/game.dart';
import '../features/forge/domain/mpc/mpc_art.dart';
import '../features/forge/domain/ports/cache_inspector.dart';
import '../features/forge/presentation/widgets/card_tile.dart'
    show thumbnailHosts;
import 'app_info.dart';
import 'kept_thumbnail.dart';

/// Ce que les racines desktop et mobile montent pour MPC Autofill (FT-138).
class MpcWiring {
  const MpcWiring({
    required this.support,
    required this.store,
    required this.inspectors,
  });

  /// À donner à Magic.
  final MpcSupport support;
  final MpcImageStore store;

  /// À passer à l'inspecteur de cache (« Vider le cache »).
  final List<CacheInspector> inspectors;
}

/// `null` dans une build destinée à un store ([storeBuild]) : ni accord des
/// admins de MPC Autofill, ni licence sur les images (Q12). Le site n'appelle
/// jamais cette fonction.
MpcWiring? wireMpc({
  required http.Client client,
  required String cacheRoot,
  required bool storeBuild,
}) {
  if (storeBuild) return null;
  final directory = Directory(p.join(cacheRoot, 'mpc'));
  final catalog = HttpMpcCatalog(
    client: client,
    directory: directory,
    userAgent: mpcUserAgent,
  );
  final store = MpcImageStore(
    directory: directory,
    client: client,
    userAgent: mpcUserAgent,
  );
  thumbnailHosts[MpcArt.host] = keptThumbnail(store.thumbnail);
  return MpcWiring(
    support: MpcSupport(catalog: catalog, images: store),
    store: store,
    inspectors: [catalog, store],
  );
}

/// L'app et sa version, sans nom ni adresse de personne. Version encore
/// inconnue : le nom seul.
String mpcUserAgent() =>
    RegExp(r'^\d').hasMatch(appVersion) ? '$appName/$appVersion' : appName;
