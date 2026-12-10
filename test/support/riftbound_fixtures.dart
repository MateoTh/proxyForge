import 'dart:io';

import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';

/// FT-119 : fixtures Riftbound, relevées le 2026-12-10.
///
/// - `gallery_extract.json`, `dotgg_extract.json` : la galerie officielle et
///   l'index DotGG, réduits à 92 cartes et aux champs lus ;
/// - `catalog_extract.json` : le catalogue que `gen_catalog.dart` en tire ;
/// - `piltover_volibear.txt`, `piltover_akali_sideboard.txt` : deux exports
///   « Text list » réels de Piltover Archive ; `riot_article.txt` :
///   reconstruit (en-têtes `Main Deck` et `Rune Pool`, sans `:`).
const String riftboundFixtures = 'test/fixtures/riftbound';

String riftboundFixture(String name) =>
    File('$riftboundFixtures/$name').readAsStringSync();

/// Le catalogue de fixture.
RiftboundCatalog fixtureRiftboundCatalog() =>
    RiftboundCatalog.parse(riftboundFixture('catalog_extract.json'));

/// Le chargeur du catalogue de fixture, pour `riftboundGame` et
/// `RiftboundSource`.
Future<RiftboundCatalog> loadFixtureRiftboundCatalog() async =>
    fixtureRiftboundCatalog();

/// Le vrai asset embarqué.
RiftboundCatalog realRiftboundCatalog() =>
    RiftboundCatalog.parse(File(riftboundCatalogAsset).readAsStringSync());
