import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// FT-118 lot 2 : Yugipedia rejoué depuis `test/fixtures/yugioh/yugipedia`
/// (réponses de `api.php` capturées le 2026-12-10 ; wikitexte coupé après le
/// champ `password`). Un client HTTP qui choisit la fixture d'après la
/// requête et note chaque URL.
class FixtureYugipedia {
  static const String dir = 'test/fixtures/yugioh/yugipedia';

  /// Toutes les requêtes reçues, API et images.
  final List<http.Request> requests = [];

  /// Octets servis pour toute image de `img.yugipedia.com`.
  List<int> image = const [0x89, 0x50, 0x4E, 0x47, 1, 2, 3];

  Iterable<Uri> get api =>
      requests.map((r) => r.url).where((u) => u.host == 'yugipedia.com');

  Iterable<Uri> get images =>
      requests.map((r) => r.url).where((u) => u.host == 'img.yugipedia.com');

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    final url = request.url;
    if (url.host == 'img.yugipedia.com') {
      return http.Response.bytes(image, 200);
    }
    final q = url.queryParameters;
    final titles = q['titles'] ?? '';
    final String file;
    int status = 200;
    if (q.containsKey('pithumbsize')) {
      file = 'erreur_thumbsize';
      status = 403;
    } else if (q['prop'] == 'imageinfo') {
      file = 'imageinfo_ash-blossom';
    } else if (q['prop'] == 'revisions') {
      file = titles == 'Dark Magician'
          ? 'wikitext_dark-magician'
          : 'wikitext_ash-blossom';
    } else if (titles.startsWith('13597785|')) {
      file = 'pages_ycs';
    } else if (titles.contains('Ash Blossom') || titles == '14558127') {
      file = 'pages_ash';
    } else {
      file = 'pages_mixte';
    }
    return http.Response(
      File('$dir/$file.json').readAsStringSync(),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  });
}
