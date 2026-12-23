import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../domain/models/cache_stats.dart';
import '../../domain/mpc/mpc_art.dart';
import '../../domain/mpc/mpc_image.dart';
import '../../domain/ports/cache_inspector.dart';
import '../../domain/ports/mpc_catalog.dart';
import '../scryfall_throttle.dart' show Clock, Delay, realDelay;
import 'serial_lane.dart';

/// Le catalogue de `mpcfill.com` (FT-138), par ses routes `/2/`.
///
/// Le serveur est communautaire, il est sollicité avec retenue :
///
/// - une requête à la fois, une seconde au moins après chaque réponse ;
/// - une recherche puis un détail par tranche de 1 000 images ; la carte
///   cherchée est gardée jusqu'à la fermeture de l'app ;
/// - les sources sont gardées [sourcesLifetime] sur le disque ;
/// - aucune relance : une panne se dit, « Réessayer » refait l'étape qui a
///   échoué ; un 403 ou un 429 arrête tout jusqu'au prochain lancement.
class HttpMpcCatalog implements MpcCatalog, CacheInspector {
  HttpMpcCatalog({
    required this.client,
    required this.directory,
    required this.userAgent,
    this.clock = DateTime.now,
    Delay delay = realDelay,
  }) : _lane = SerialLane(gap: gap, clock: clock, delay: delay);

  static const String host = 'mpcfill.com';
  static const Duration gap = Duration(seconds: 1);
  static const Duration timeout = Duration(seconds: 30);
  static const Duration sourcesLifetime = Duration(days: 7);

  /// Limite du serveur pour `/2/cards/`.
  static const int detailsPerRequest = 1000;

  /// Seule origine dont on sait lire les vignettes et les images.
  static const String _drive = 'Google Drive';

  final http.Client client;

  /// Où garder la liste des sources.
  final Directory directory;
  final String Function() userAgent;
  final Clock clock;
  final SerialLane _lane;

  final Map<MpcQuery, _Search> _searches = {};
  List<int>? _sources;
  bool _refused = false;

  /// Une recherche à la fois : deux cartes ouvertes coup sur coup ne
  /// demandent pas deux fois les sources.
  Future<void> _tail = Future.value();

  @override
  Future<Map<String, List<MpcImage>>> search(MpcQuery query) {
    final search = _searches.putIfAbsent(query, () => _Search(query));
    search.abandoned = false;
    if (search.running case final running?) return running;
    final result = search.running = _tail.then((_) => _run(search));
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  void abandon() {
    for (final s in _searches.values) {
      if (s.running != null) s.abandoned = true;
    }
  }

  Future<Map<String, List<MpcImage>>> _run(_Search s) async {
    try {
      final sources = _sources ??= await _readSources() ?? await _askSources(s);
      final ids = s.ids ??= await _askIds(s, sources);
      final all = {for (final list in ids.values) ...list}.toList();
      while (s.asked < all.length) {
        final slice = all.skip(s.asked).take(detailsPerRequest).toList();
        s.images.addAll(await _askDetails(s, slice));
        s.asked += slice.length;
      }
      return {
        for (final MapEntry(key: name, value: list) in ids.entries)
          name: [for (final id in list) ?s.images[id]],
      };
    } finally {
      // Réussie, la recherche se relit de ce qui est gardé ; échouée, elle
      // reprend à l'étape manquante.
      s.running = null;
    }
  }

  Future<List<int>> _askSources(_Search s) async {
    final json = await _send(s, 'GET', '/2/sources/');
    final sources = _parse(
      () => [
        for (final v in (json['results']! as Map).values)
          (v as Map)['pk']! as int,
      ],
    );
    await _writeSources(sources);
    return sources;
  }

  Future<Map<String, List<String>>> _askIds(
    _Search s,
    List<int> sources,
  ) async {
    final type = s.query.token ? 'TOKEN' : 'CARD';
    final json = await _send(s, 'POST', '/2/editorSearch/', {
      'queries': [
        for (final name in s.query.names)
          {'query': name.toLowerCase(), 'cardType': type},
      ],
      'searchSettings': {
        'searchTypeSettings': {'fuzzySearch': false, 'filterCardbacks': false},
        'sourceSettings': {
          'sources': [
            for (final pk in sources) [pk, true],
          ],
        },
        'filterSettings': {
          'minimumDPI': 0,
          'maximumDPI': 1500,
          'maximumSize': 30,
          'languages': const <String>[],
          'includesTags': const <String>[],
          'excludesTags': const <String>[],
        },
      },
    });
    return _parse(() {
      final results = json['results']! as Map;
      return {
        for (final name in s.query.names)
          name: [
            // Un nom sans image peut manquer à la réponse.
            if ((results[name.toLowerCase()] as Map?)?[type]
                case final List ids)
              for (final id in ids) id as String,
          ],
      };
    });
  }

  Future<Map<String, MpcImage>> _askDetails(_Search s, List<String> ids) async {
    final json = await _send(s, 'POST', '/2/cards/', {'cardIdentifiers': ids});
    return _parse(
      () => {
        for (final v in (json['results']! as Map).values)
          if (_imageOf(v as Map) case final image?) image.id: image,
      },
    );
  }

  /// `null` : une image qu'on ne saurait pas aller chercher.
  static MpcImage? _imageOf(Map<Object?, Object?> v) {
    final id = v['identifier']! as String;
    if (v['sourceType'] != _drive || !MpcArt.idPattern.hasMatch(id)) {
      return null;
    }
    return MpcImage(
      id: id,
      name: v['name']! as String,
      creator: v['sourceName']! as String,
      dpi: v['dpi']! as int,
      tags: [for (final t in v['tags']! as List) t as String],
    );
  }

  /// Une réponse d'une autre forme que celle attendue vaut une panne.
  static T _parse<T>(T Function() read) {
    try {
      return read();
    } on TypeError {
      throw const MpcCatalogError(refused: false);
    }
  }

  Future<Map<String, Object?>> _send(
    _Search s,
    String method,
    String path, [
    Object? body,
  ]) => _lane.run(
    () async {
      final http.Response response;
      try {
        final url = Uri.https(host, path);
        final headers = {
          'User-Agent': userAgent(),
          'Accept': 'application/json',
          if (body != null) 'Content-Type': 'application/json',
        };
        response =
            await (method == 'GET'
                    ? client.get(url, headers: headers)
                    : client.post(
                        url,
                        headers: headers,
                        body: jsonEncode(body),
                      ))
                .timeout(timeout);
      } on Exception {
        throw const MpcCatalogError(refused: false);
      }
      if (response.statusCode == 403 || response.statusCode == 429) {
        _refused = true;
        throw const MpcCatalogError(refused: true);
      }
      if (response.statusCode != 200) {
        throw const MpcCatalogError(refused: false);
      }
      try {
        return jsonDecode(utf8.decode(response.bodyBytes))
            as Map<String, Object?>;
      } on FormatException {
        throw const MpcCatalogError(refused: false);
      } on TypeError {
        throw const MpcCatalogError(refused: false);
      }
    },
    check: () {
      if (_refused) throw const MpcCatalogError(refused: true);
      if (s.abandoned) {
        // Libérée tout de suite : une réouverture relance la recherche.
        s.running = null;
        throw const MpcSearchAbandoned();
      }
    },
  );

  File get _sourcesFile => File(p.join(directory.path, 'sources.json'));

  /// `null` : absentes, périmées ou illisibles.
  Future<List<int>?> _readSources() async {
    try {
      final json =
          jsonDecode(await _sourcesFile.readAsString()) as Map<String, Object?>;
      final at = DateTime.parse(json['at']! as String);
      if (clock().difference(at) >= sourcesLifetime) return null;
      return [for (final pk in json['sources']! as List) pk as int];
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Un disque plein n'empêche pas de chercher : les sources servent déjà.
  Future<void> _writeSources(List<int> sources) async {
    try {
      await directory.create(recursive: true);
      final part = File('${_sourcesFile.path}.part');
      await part.writeAsString(
        jsonEncode({'at': clock().toIso8601String(), 'sources': sources}),
        flush: true,
      );
      await part.rename(_sourcesFile.path);
    } on FileSystemException {
      return;
    }
  }

  @override
  Future<CacheStats?> stats() async => CacheStats(
    path: directory.path,
    bytes: await _sourcesFile.exists() ? await _sourcesFile.length() : 0,
    imageCount: 0,
  );

  @override
  Future<void> clear() async {
    if (await _sourcesFile.exists()) await _sourcesFile.delete();
  }
}

/// Une carte cherchée dans la séance, et où en est sa recherche.
class _Search {
  _Search(this.query);

  final MpcQuery query;
  Future<Map<String, List<MpcImage>>>? running;
  bool abandoned = false;
  Map<String, List<String>>? ids;

  /// Combien d'identifiants ont déjà leur détail.
  int asked = 0;
  final Map<String, MpcImage> images = {};
}
