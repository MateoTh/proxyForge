import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_art.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_image.dart';
import 'package:proxyforge/features/forge/domain/ports/mpc_catalog.dart';
import 'package:proxyforge/features/forge/domain/ports/mpc_images.dart';

/// Une réponse enregistrée par l'essai du 2026-12-22, réduite aux champs lus.
String mpcFixture(String name) =>
    File('test/fixtures/mpc_autofill/$name.json').readAsStringSync();

/// Le serveur du catalogue, rejoué : compte les requêtes, ne sort jamais.
class FakeMpcServer {
  FakeMpcServer({this.onRequest});

  /// Réponse particulière à une requête ; `null` : la réponse enregistrée.
  Future<http.Response>? Function(http.Request request)? onRequest;

  final List<http.Request> requests = [];
  int _open = 0;
  int maxOpen = 0;

  List<String> get paths => [for (final r in requests) r.url.path];

  Map<String, Object?> bodyOf(int index) =>
      jsonDecode(requests[index].body) as Map<String, Object?>;

  late final http.Client client = MockClient((r) async {
    requests.add(r);
    _open++;
    if (_open > maxOpen) maxOpen = _open;
    try {
      final special = onRequest?.call(r);
      if (special != null) return await special;
      return http.Response.bytes(
        utf8.encode(
          mpcFixture(switch (r.url.path) {
            '/2/sources/' => 'sources',
            '/2/editorSearch/' => 'editor_search',
            '/2/cards/' => 'cards',
            _ => throw StateError('route inattendue : ${r.url}'),
          }),
        ),
        200,
      );
    } finally {
      _open--;
    }
  });
}

/// Catalogue scripté pour l'interface.
class FakeMpcCatalog implements MpcCatalog {
  FakeMpcCatalog({this.results = const {}, this.error, this.gate});

  Map<String, List<MpcImage>> results;
  Object? error;
  Completer<void>? gate;
  final List<MpcQuery> queries = [];
  int abandoned = 0;

  @override
  Future<Map<String, List<MpcImage>>> search(MpcQuery query) async {
    queries.add(query);
    if (gate case final g?) await g.future;
    if (error case final e?) throw e;
    return {for (final n in query.names) n: results[n] ?? const []};
  }

  @override
  void abandon() => abandoned++;
}

/// Images pleines scriptées : `/mpc/<id>.jpg`, [error] pour les ids de
/// [failing].
class FakeMpcImages implements MpcImages {
  FakeMpcImages({Set<String>? failing, this.error, this.gate})
    : failing = failing ?? {};

  Set<String> failing;
  Object? error;
  Completer<void>? gate;
  final List<String> fetched = [];
  int aborted = 0;
  final Set<String> _kept = {};

  @override
  Future<CachedImage> fetch(MpcArt art) async {
    if (_kept.contains(art.id)) {
      return CachedImage(path: '/mpc/${art.id}.jpg', fromCache: true);
    }
    fetched.add(art.id);
    if (gate case final g?) await g.future;
    if (failing.contains(art.id)) throw error!;
    _kept.add(art.id);
    return CachedImage(path: '/mpc/${art.id}.jpg', fromCache: false);
  }

  @override
  void abort() => aborted++;

  @override
  bool thumbnailsRefused = false;
  final List<Uri> retried = [];

  @override
  void retryThumbnail(Uri url) => retried.add(url);
}

MpcImage mpcImage(
  String id, {
  String name = 'Lightning Bolt',
  String creator = 'Dom',
  int dpi = 1200,
  List<String> tags = const [],
}) => MpcImage(id: id, name: name, creator: creator, dpi: dpi, tags: tags);
