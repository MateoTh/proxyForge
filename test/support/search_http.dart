import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// FT-140 : un catalogue rejoué. [answer] rend le chemin d'une fixture (sous
/// `test/fixtures/`), `null` pour une réponse 404 ; [status] force un code.
class SearchHttpFake {
  SearchHttpFake(this.answer);

  final String? Function(http.Request request) answer;
  final List<http.Request> requests = [];
  int? status;
  bool down = false;

  /// Fixtures servies avec un autre code que 200 (« aucune carte »).
  final Map<String, int> statusOf = {};

  Iterable<Map<String, String>> get queries =>
      requests.map((r) => r.url.queryParameters);

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    if (down) throw const SocketException('down');
    if (status case final code?) return http.Response('{}', code);
    final name = answer(request);
    if (name == null) return http.Response('{}', 404);
    return http.Response(
      File('test/fixtures/$name').readAsStringSync(),
      statusOf[name] ?? 200,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  });
}
