// FT-119 AC-1 : écrit `assets/riftbound/catalog.json`, le catalogue Riftbound
// embarqué, à partir de la galerie officielle et de l'index des images de
// DotGG. Lancé à la main à chaque extension :
//
//   dart run tool/riftbound/gen_catalog.dart
//
// Deux requêtes, une par site ; c'est le seul code du dépôt qui les contacte.
// Pour rejouer des copies locales : `--gallery <page.html> --dotgg <index.json>`.
// En cas d'échec (code de sortie 1), rien n'est écrit : la galerie a changé.
import 'dart:convert';
import 'dart:io';

import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';

const String galleryUrl = 'https://playriftbound.com/en-us/card-gallery/';
const String dotggUrl =
    'https://api.dotgg.gg/cgfw/getcards?game=riftbound&mode=indexed';

const String _riotImages =
    'https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/';
const String _dotggImages = 'https://static.dotgg.gg/riftbound/cards/';

/// Rang et année de sortie des extensions connues. Une extension absente de
/// cette table arrête le script : à renseigner ici avant de régénérer.
const Map<String, ({int rank, int year})> knownSets = {
  'OGN': (rank: 1, year: 2025),
  'OGS': (rank: 2, year: 2025),
  'SFD': (rank: 3, year: 2026),
  'UNL': (rank: 4, year: 2026),
  'VEN': (rank: 5, year: 2026),
  'RAD': (rank: 6, year: 2026),
};

/// Ce que le script ne sait pas lire : message pour la console.
class CatalogError implements Exception {
  const CatalogError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Le JSON `__NEXT_DATA__` de la page de la galerie.
Object? extractNextData(String html) {
  final m = RegExp(
    r'<script id="__NEXT_DATA__"[^>]*>(.*?)</script>',
    dotAll: true,
  ).firstMatch(html);
  if (m == null) {
    throw const CatalogError(
      'Galerie : pas de bloc __NEXT_DATA__ dans la page. La galerie a changé.',
    );
  }
  try {
    return jsonDecode(m.group(1)!);
  } on FormatException {
    throw const CatalogError('Galerie : __NEXT_DATA__ illisible.');
  }
}

Object? _at(Object? json, List<String> path) {
  var node = json;
  for (final key in path) {
    node = node is Map ? node[key] : null;
  }
  return node;
}

List<String> _ids(Object? list) => [
  if (list is List)
    for (final e in list)
      if (e is Map && e['id'] is String) e['id'] as String,
];

/// Le catalogue, tel qu'il est écrit dans l'asset, à partir du JSON de la
/// galerie ([gallery], `__NEXT_DATA__`) et de l'index DotGG ([dotgg]).
/// Fonction pure. Lève une [CatalogError] si le chemin de la galerie a
/// changé, s'il y a moins de [minCards] cartes, si une extension est
/// inconnue ou si deux cartes ont la même extension et le même numéro.
Map<String, Object?> buildCatalog(
  Object? gallery,
  Object? dotgg, {
  int minCards = 1000,
}) {
  final blades = _at(gallery, ['props', 'pageProps', 'page', 'blades']);
  final blade = blades is List
      ? blades
            .whereType<Map>()
            .where((b) => _at(b, ['cards', 'items']) is List)
            .firstOrNull
      : null;
  final items = _at(blade, ['cards', 'items']);
  final setItems = _at(blade, ['sets', 'items']);
  if (items is! List || setItems is! List) {
    throw const CatalogError(
      'Galerie : props.pageProps.page.blades[…].cards.items ou sets.items '
      'introuvable. Le chemin de la galerie a changé.',
    );
  }
  if (items.length < minCards) {
    throw CatalogError(
      'Galerie : ${items.length} cartes lues, au moins $minCards attendues.',
    );
  }

  // Index DotGG : identifiant en majuscules → fichier de l'image.
  final names = _at(dotgg, ['names']);
  final rows = _at(dotgg, ['data']);
  final idAt = names is List ? names.indexOf('id') : -1;
  final imageAt = names is List ? names.indexOf('image') : -1;
  if (rows is! List || idAt < 0 || imageAt < 0) {
    throw const CatalogError(
      'DotGG : colonnes « id » et « image » introuvables. L\'index a changé.',
    );
  }
  final files = <String, String>{};
  for (final row in rows) {
    if (row is! List || row.length <= idAt || row.length <= imageAt) continue;
    final id = row[idAt];
    final image = row[imageAt];
    if (id is! String || image is! String) continue;
    if (!image.startsWith(_dotggImages)) continue;
    final file = image.substring(_dotggImages.length);
    if (file.isEmpty || file.contains('/')) continue;
    files[id.toUpperCase()] = file;
  }

  final sets = <String, Map<String, Object?>>{};
  for (final s in setItems) {
    final id = s is Map ? s['id'] : null;
    final name = s is Map ? s['name'] : null;
    final total = s is Map ? s['collectorNumberMax'] : null;
    if (id is! String || name is! String || total is! int) {
      throw const CatalogError(
        'Galerie : extension illisible dans sets.items.',
      );
    }
    final known = knownSets[id];
    if (known == null) {
      throw CatalogError(
        'Extension inconnue : $id ($name). Renseigner son rang et son année '
        'de sortie dans knownSets (tool/riftbound/gen_catalog.dart).',
      );
    }
    sets[id] = {
      'code': id.toLowerCase(),
      'name': name,
      'total': total,
      'rank': known.rank,
      'year': known.year,
    };
  }

  final cards = <Map<String, Object?>>[];
  final seen = <String, String>{};
  for (final item in items) {
    final id = item is Map ? item['id'] : null;
    final name = item is Map ? item['name'] : null;
    final setId = _at(item, ['set', 'value', 'id']);
    final publicCode = item is Map ? item['publicCode'] : null;
    final url = _at(item, ['cardImage', 'url']);
    final width = _at(item, ['cardImage', 'dimensions', 'width']);
    final height = _at(item, ['cardImage', 'dimensions', 'height']);
    if (id is! String ||
        name is! String ||
        setId is! String ||
        publicCode is! String ||
        url is! String ||
        width is! int ||
        height is! int) {
      throw CatalogError('Galerie : carte illisible ($id).');
    }
    final set = sets[setId];
    if (set == null) {
      throw CatalogError('Extension inconnue : $setId (carte $id).');
    }
    final raw = publicCode.split('/').first;
    final number = raw.toUpperCase().startsWith('$setId-')
        ? RiftboundCatalog.normalizeNumber(raw.substring(setId.length + 1))
        : null;
    if (number == null) {
      throw CatalogError('Galerie : code illisible « $publicCode » ($id).');
    }
    final code = '${set['code']}-$number';
    if (seen[code] case final other?) {
      throw CatalogError('Deux cartes pour $code : $other et $id.');
    }
    seen[code] = id;
    final file = Uri.parse(url).pathSegments.lastOrNull;
    if (!url.startsWith(_riotImages) || file == null || file.isEmpty) {
      throw CatalogError('Galerie : image inattendue pour $id : $url');
    }
    final subtitle = item is Map ? item['subtitle'] : null;
    final tags = _at(item, ['tags', 'tags']);
    final artists = _at(item, ['illustrator', 'values']);
    final artist = [
      if (artists is List)
        for (final a in artists)
          if (a is Map && a['label'] is String) a['label'] as String,
    ].join(', ');
    final type = _ids(_at(item, ['cardType', 'type'])).join(' ');
    final supertype = _ids(_at(item, ['cardType', 'superType'])).join(' ');
    // `ogn-202a-298` → `OGN-202A` ; `rad-r04a` tel quel.
    final upper = id.toUpperCase();
    final cut = upper.lastIndexOf('-');
    final dotggFile = files[upper] ?? files[upper.substring(0, cut)];
    cards.add({
      'id': id,
      'set': set['code'],
      'number': number,
      'name': name,
      if (subtitle is String && subtitle.isNotEmpty) 'subtitle': subtitle,
      if (tags is List && tags.isNotEmpty) 'tags': tags.cast<String>(),
      if (type.isNotEmpty) 'type': type,
      if (supertype.isNotEmpty) 'supertype': supertype,
      if (artist.isNotEmpty) 'artist': artist,
      'image': file,
      'w': width,
      'h': height,
      'dotgg': ?dotggFile,
    });
  }
  int rank(Map<String, Object?> c) =>
      sets[(c['set'] as String).toUpperCase()]!['rank'] as int;
  cards.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    return r != 0
        ? r
        : (a['number'] as String).compareTo(b['number'] as String);
  });
  final ordered = sets.values.toList()
    ..sort((a, b) => (a['rank'] as int).compareTo(b['rank'] as int));
  return {'sets': ordered, 'cards': cards};
}

/// Le catalogue en JSON, une carte par ligne (diff lisible).
String encodeCatalog(Map<String, Object?> catalog) {
  final out = StringBuffer('{\n"sets": [\n');
  final sets = catalog['sets'] as List;
  out.writeln(sets.map(jsonEncode).join(',\n'));
  out.writeln('],\n"cards": [');
  final cards = catalog['cards'] as List;
  out.writeln(cards.map(jsonEncode).join(',\n'));
  out.writeln(']\n}');
  return out.toString();
}

Future<String> _get(HttpClient client, String url) async {
  final request = await client.getUrl(Uri.parse(url));
  final response = await request.close();
  if (response.statusCode != 200) {
    await response.drain<void>();
    throw CatalogError('$url : HTTP ${response.statusCode}.');
  }
  return response.transform(utf8.decoder).join();
}

String? _option(List<String> args, String name) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}

Future<void> main(List<String> args) async {
  final output = _option(args, '--out') ?? riftboundCatalogAsset;
  final client = HttpClient();
  try {
    final galleryFile = _option(args, '--gallery');
    final dotggFile = _option(args, '--dotgg');
    final html = galleryFile != null
        ? File(galleryFile).readAsStringSync()
        : await _get(client, galleryUrl);
    final index = dotggFile != null
        ? File(dotggFile).readAsStringSync()
        : await _get(client, dotggUrl);
    Object? dotgg;
    try {
      dotgg = jsonDecode(index);
    } on FormatException {
      throw const CatalogError('DotGG : index illisible.');
    }
    final catalog = buildCatalog(extractNextData(html), dotgg);
    File(output)
      ..createSync(recursive: true)
      ..writeAsStringSync(encodeCatalog(catalog));
    final cards = catalog['cards'] as List;
    final withDotgg = cards.where((c) => (c as Map)['dotgg'] != null).length;
    stdout.writeln(
      '$output : ${cards.length} cartes, ${(catalog['sets'] as List).length} '
      'extensions, $withDotgg images DotGG.',
    );
  } on CatalogError catch (e) {
    stderr.writeln('Échec : ${e.message}');
    exitCode = 1;
  } on IOException catch (e) {
    stderr.writeln('Échec : $e');
    exitCode = 1;
  } finally {
    client.close();
  }
}
