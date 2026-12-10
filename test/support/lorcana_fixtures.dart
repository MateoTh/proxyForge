import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/lorcana/dreamborn_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_index_store.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcanajson_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

/// FT-116 : LorcanaJSON et dreamborn.ink rejoués depuis
/// `test/fixtures/lorcana`, extraits des vrais fichiers le 2026-12-10 (mêmes
/// structures, réduits à une soixantaine de cartes).
const String lorcanaFixtures = 'test/fixtures/lorcana';

/// Le deck « Sonic Boom Infinity » (21 lignes, 60 cartes), reconstruit.
String sonicBoomDeck() =>
    File('$lorcanaFixtures/dreamborn_sonic_boom.txt').readAsStringSync();

/// Le jour des tests : une extension sans date sort « aujourd'hui ».
DateTime lorcanaToday() => DateTime(2026, 12, 10);

/// Client HTTP simulé : chaque URL connue rend son fichier de fixture, les
/// autres 404. [status] force un code par URL (fin de chemin) ; [down]
/// coupe le réseau pour les URL qui contiennent une de ses chaînes.
class LorcanaHttp {
  LorcanaHttp({Map<String, int>? status, Set<String>? down})
    : status = status ?? {},
      down = down ?? {};

  final Map<String, int> status;
  final Set<String> down;

  /// URL demandées, dans l'ordre.
  final List<Uri> requests = [];

  /// En-têtes de chaque requête.
  final List<Map<String, String>> headers = [];

  /// Corps remplacés, par fin de chemin (`en/metadata.json`).
  final Map<String, String> bodies = {};

  List<String> get paths => [for (final u in requests) u.path];

  static String? _file(Uri uri) {
    final lj = RegExp(r'^/files/current/(\w+)/(metadata|allCards)\.json$')
        .firstMatch(uri.path);
    if (uri.host == 'lorcanajson.org' && lj != null) {
      // Une seule fixture de métadonnées : la date est la même partout.
      return lj.group(2) == 'metadata'
          ? 'lorcanajson/metadata_en.json'
          : 'lorcanajson/allCards_${lj.group(1)}.json';
    }
    final db = RegExp(r'^/cache/(\w+)/(cards|sets)\.json$')
        .firstMatch(uri.path);
    if (uri.host == 'dreamborn.ink' && db != null) {
      return db.group(2) == 'sets'
          ? 'dreamborn/sets.json'
          : 'dreamborn/cards_${db.group(1)}.json';
    }
    return null;
  }

  late final http.Client client = MockClient((request) async {
    requests.add(request.url);
    headers.add(request.headers);
    final url = request.url.toString();
    if (down.any(url.contains)) throw const SocketException('coupé');
    for (final MapEntry(key: end, value: code) in status.entries) {
      if (url.endsWith(end)) return http.Response('', code);
    }
    for (final MapEntry(key: end, value: body) in bodies.entries) {
      if (url.endsWith(end)) {
        return http.Response.bytes(utf8.encode(body), 200);
      }
    }
    final name = _file(request.url);
    final file = name == null ? null : File('$lorcanaFixtures/$name');
    if (file == null || !file.existsSync()) return http.Response('', 404);
    return http.Response.bytes(file.readAsBytesSync(), 200);
  });
}

/// Index gardés en mémoire, à la place du disque.
class MemoryIndexStore implements LorcanaIndexStore {
  MemoryIndexStore([Map<String, String>? initial]) : entries = {...?initial};

  final Map<String, String> entries;
  final List<String> reads = [];
  final List<String> writes = [];

  @override
  Future<String?> read(String lang) async {
    reads.add(lang);
    return entries[lang];
  }

  @override
  Future<void> write(String lang, String json) async {
    writes.add(lang);
    entries[lang] = json;
  }
}

/// `LorcanaJsonGateway` sur les fixtures, sans attente entre deux tentatives.
LorcanaJsonGateway fixtureLorcanaJson({
  LorcanaHttp? http,
  LorcanaIndexStore? store,
}) => LorcanaJsonGateway(
  client: (http ?? LorcanaHttp()).client,
  store: store ?? MemoryIndexStore(),
  clock: lorcanaToday,
  delay: (_) async {},
);

/// `DreambornGateway` sur les fixtures.
DreambornGateway fixtureDreamborn({LorcanaHttp? http}) => DreambornGateway(
  client: (http ?? LorcanaHttp()).client,
  clock: lorcanaToday,
  delay: (_) async {},
);

/// Passerelle qui compte ses appels, ou qui échoue.
class CountingLorcana implements LorcanaGateway {
  CountingLorcana(this.inner, {this.error});

  final LorcanaGateway inner;
  final SourceError? error;
  final List<CardLanguage> calls = [];

  @override
  String get sourceName => inner.sourceName;

  @override
  String get sourceHost => inner.sourceHost;

  @override
  List<CardLanguage> get languages => inner.languages;

  @override
  Future<List<LorcanaCard>> cards(CardLanguage lang) {
    calls.add(lang);
    if (error case final e?) throw e;
    return inner.cards(lang);
  }
}
