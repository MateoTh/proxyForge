// FT-127 : fumée sur le vrai Yugipedia. Hors suite (réseau) : lancé à la
// main, `flutter test tool/smoke/ft127_yugipedia_showcase_test.dart`. Il
// vérifie que les huit vignettes 300 px de la planche d'exemple du web
// existent toujours : le wiki ne les fabrique pas à la demande, une purge
// laisserait des places dessinées. Une requête toutes les 1 100 ms, avec un
// User-Agent descriptif (règles de Yugipedia).
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:proxyforge/features/forge/presentation/games/yugioh.dart';

void main() {
  test('FT-127 smoke: the eight thumbnails answer', () async {
    final client = http.Client();
    addTearDown(client.close);
    var total = 0;
    final missing = <String>[];
    for (final card in yugiohWebShowcase) {
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      final r = await client.get(
        card.image,
        headers: const {'User-Agent': 'proxyforge-dev'},
      );
      final type = r.headers['content-type'] ?? '';
      // ignore: avoid_print
      print(
        '${r.statusCode} $type ${r.bodyBytes.length} octets — ${card.name}',
      );
      if (r.statusCode != 200 || !type.startsWith('image/png')) {
        missing.add(card.name);
      }
      total += r.bodyBytes.length;
    }
    // ignore: avoid_print
    print('Total : $total octets');
    expect(missing, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
