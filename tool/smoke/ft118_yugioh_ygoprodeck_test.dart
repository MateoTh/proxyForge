// FT-118 AC-9 : fumée sur le vrai YGOPRODeck. Hors suite (réseau) : lancé à
// la main, `flutter test tool/smoke/ft118_yugioh_ygoprodeck_test.dart`. Il
// résout le deck entier de la fixture en une requête, liste les artworks de
// Dark Magician, résout deux noms français, télécharge trois images dans un
// dossier temporaire par le magasin des images gardées, les mesure, puis les
// redemande (zéro requête) ; le compte rendu est écrit dans
// refs/multi-jeux/qa/ft118-fumee.txt.
//
// Règles de YGOPRODeck : 20 requêtes par seconde au plus, une image demandée
// une seule fois puis gardée. Ne pas relancer cet essai sans raison : chaque
// lancement redemande les trois images (dossier temporaire).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/yugioh/http_ygoprodeck_gateway.dart';
import 'package:proxyforge/features/forge/data/yugioh/kept_image_store.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_source.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';

/// Compte les requêtes, par hôte.
class _Counting extends http.BaseClient {
  _Counting(this._inner);

  final http.Client _inner;
  final List<Uri> requests = [];

  int to(String host) => requests.where((u) => u.host == host).length;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request.url);
    return _inner.send(request);
  }
}

void main() {
  test('FT-118 smoke on db.ygoprodeck.com', () async {
    final out = StringBuffer();
    void log(Object line) {
      out.writeln(line);
      // ignore: avoid_print
      print(line);
    }

    const api = 'db.ygoprodeck.com';
    const images = 'images.ygoprodeck.com';
    final client = _Counting(http.Client());
    final source = YugiohSource(gateway: HttpYgoprodeckGateway(client: client));
    const parser = YugiohDeckParser();

    log('FT-118, fumée YGOPRODeck, ${DateTime.now().toIso8601String()}');
    final ydk = File('test/fixtures/yugioh/ycs_santiago_748906.ydk')
        .readAsStringSync();
    final parsed = parser.parse(ydk);
    log(
      '.ydk : ${parsed.entries.fold(0, (n, e) => n + e.qty)} cartes, '
      '${parsed.entries.length} distinctes, non reconnues : '
      '${parsed.unrecognized.length}',
    );

    final clock = Stopwatch()..start();
    final result = await source.resolve(parsed.entries);
    log(
      'Résolues : ${result.resolved.length}, introuvables : '
      '${result.notFound.map((n) => n.name).toList()}, requêtes API : '
      '${client.to(api)} (${clock.elapsed.inMilliseconds} ms)',
    );
    for (final e in parsed.entries.take(5)) {
      final c = result.resolved[e.key];
      log('  ${e.qty} ${e.number} → ${c?.name} (${c?.faces.single.imageUrl})');
    }

    // La liste texte du même deck donne les mêmes cartes (par identité).
    final list = parser.parse(
      File('test/fixtures/yugioh/ycs_santiago_748906.txt').readAsStringSync(),
    );
    final before = client.to(api);
    final byName = await source.resolve(list.entries);
    final sameCards = byName.resolved.values
        .map((c) => c.identity)
        .toSet()
        .difference(result.resolved.values.map((c) => c.identity).toSet());
    log(
      'Liste texte : ${byName.resolved.length} résolues, introuvables : '
      '${byName.notFound.map((n) => n.name).toList()}, identités hors du '
      '.ydk : $sameCards, requêtes API : ${client.to(api) - before}',
    );

    clock.reset();
    final dark = await source.resolve(parser.parse('3 46986415').entries);
    final card = dark.resolved.values.single;
    final variants = PrintingCatalog.build(
      await source.printings(card.identity!),
      current: card.key,
    );
    log(
      '« 3 46986415 » → ${card.name}, artwork ${card.number} ; artworks : '
      '${variants.map((v) => v.number).toList()} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );

    final french = await source.resolve(
      parser
          .parse(
            '3 Floraison de Cendres et Joyeux Printemps\n1 Magicien Sombre',
          )
          .entries,
    );
    log(
      'Noms français : '
      '${french.resolved.values.map((c) => '${c.name} (${c.number})').toList()}'
      ', introuvables : ${french.notFound.map((n) => n.name).toList()}',
    );
    final apiRequests = client.to(api);

    final dir = Directory.systemTemp.createTempSync('ft118_fumee_');
    final store = KeptImageStore(directory: dir, client: client);
    final urls = [
      result.resolved.values.first.faces.single.imageUrl,
      card.faces.single.imageUrl,
      result.resolved.values.first.thumbnailUrl!,
    ];
    clock.reset();
    for (final url in urls) {
      final file = await store.fetch(url);
      final image = img.decodeImage(file.readAsBytesSync())!;
      log(
        '  $url → ${image.width} × ${image.height} px, '
        '${file.lengthSync() ~/ 1024} Ko',
      );
    }
    log(
      'Images : ${urls.length} demandées, requêtes : ${client.to(images)} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );
    final asked = client.to(images);
    for (final url in urls) {
      await store.fetch(url);
    }
    // Un autre magasin sur le même dossier : une relance de l'app.
    final relaunched = KeptImageStore(directory: dir, client: client);
    for (final url in urls) {
      await relaunched.fetch(url);
    }
    log(
      'Redemandées deux fois (même magasin, puis relance) : '
      '${client.to(images) - asked} requête',
    );
    log(
      'Total : ${client.requests.length} requêtes (API $apiRequests, images '
      '${client.to(images)}) ; hôtes : '
      '${client.requests.map((u) => u.host).toSet().toList()}',
    );

    dir.deleteSync(recursive: true);
    client.close();
    File('refs/multi-jeux/qa/ft118-fumee.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(out.toString());
    expect(result.notFound, isEmpty);
    expect(client.to(images), urls.length);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
