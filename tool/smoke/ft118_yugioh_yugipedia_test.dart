// FT-118 AC-10 : fumée sur le vrai Yugipedia. Hors suite (réseau) : lancé à
// la main, `flutter test tool/smoke/ft118_yugioh_yugipedia_test.dart`. Il
// résout le deck d'exemple (par noms) et le `.ydk` (par passcodes), liste
// les introuvables et les largeurs d'image, lit les artworks d'Ash Blossom,
// résout une ligne `art:n` et télécharge deux images ; le compte rendu est
// ajouté à refs/multi-jeux/qa/ft118-fumee.txt.
//
// Règles de Yugipedia : une requête par seconde au plus (ici 1 100 ms, API
// et images sur le même cadenceur), un User-Agent descriptif.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/scryfall_throttle.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/yugioh/http_yugipedia_gateway.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_game.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_source.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugipedia_images.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';
import 'package:proxyforge/features/forge/presentation/games/yugioh.dart';

import '../../test/support/web_fakes.dart';

/// Compte les requêtes et s'identifie (hors navigateur, `User-Agent`).
class _Identified extends http.BaseClient {
  _Identified(this._inner);

  final http.Client _inner;
  final List<Uri> requests = [];

  int to(String host) => requests.where((u) => u.host == host).length;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request.url);
    request.headers['User-Agent'] = 'proxyforge-dev';
    return _inner.send(request);
  }
}

void main() {
  test('FT-118 smoke on yugipedia.com', () async {
    final out = StringBuffer();
    void log(Object line) {
      out.writeln(line);
      // ignore: avoid_print
      print(line);
    }

    const api = 'yugipedia.com';
    const imageHost = 'img.yugipedia.com';
    final client = _Identified(http.Client());
    final throttle = ScryfallThrottle(
      minInterval: HttpYugipediaGateway.interval,
    );
    final game = yugiohWebGame(
      gateway: HttpYugipediaGateway(
        client: client,
        throttle: throttle,
        headers: const {'Accept': 'application/json'},
      ),
    );
    final source = game.resolver as YugiohSource;
    const parser = YugiohDeckParser(yugipedia: true);
    final total = Stopwatch()..start();

    log('');
    log('FT-118, fumée Yugipedia (web), ${DateTime.now().toIso8601String()}');
    final clock = Stopwatch()..start();
    final example = parser.parse(yugiohCopy.exampleDecklist);
    final byName = await source.resolve(example.entries);
    log(
      'Deck d\'exemple (noms) : ${byName.resolved.length} résolues, '
      'introuvables : ${byName.notFound.map((n) => n.name).toList()}, '
      'requêtes API : ${client.to(api)} (${clock.elapsed.inMilliseconds} ms)',
    );

    clock.reset();
    final before = client.to(api);
    final ydk = parser.parse(
      File('test/fixtures/yugioh/ycs_santiago_748906.ydk').readAsStringSync(),
    );
    final result = await source.resolve(ydk.entries);
    log(
      '.ydk (passcodes) : ${result.resolved.length} résolues, introuvables : '
      '${result.notFound.map((n) => n.name).toList()}, requêtes API : '
      '${client.to(api) - before} (${clock.elapsed.inMilliseconds} ms)',
    );
    final low = result.resolved.values.where((c) => c.lowRes).length;
    log(
      'Basse définition (moins de 600 px de large) : $low sur '
      '${result.resolved.length}',
    );
    for (final c in result.resolved.values.take(6)) {
      log(
        '  ${c.name} → ${c.faces.single.imageUrl.pathSegments.last}'
        '${c.lowRes ? '  (basse définition)' : ''}',
      );
    }

    clock.reset();
    final ash = result.resolved.values.firstWhere(
      (c) => c.name == 'Ash Blossom & Joyous Spring',
    );
    final variants = PrintingCatalog.build(
      await source.printings(ash.identity!),
      current: CardKey('${ash.set}-${ash.number}'),
    );
    log(
      'Artworks d\'Ash Blossom : '
      '${variants.map((v) => 'art:${v.number}${v.isCurrent ? ' (courant)' : ''}'
          '${v.primary.lowRes ? ' basse définition' : ''}').toList()} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );
    final art = await source.resolve(
      parser.parse('1 Ash Blossom & Joyous Spring art:3').entries,
    );
    final picked = art.resolved.values.single;
    log(
      '« 1 Ash Blossom & Joyous Spring art:3 » → art:${picked.number}, '
      '${picked.faces.single.imageUrl.pathSegments.last}',
    );
    final apiRequests = client.to(api);

    clock.reset();
    final files = await VirtualFiles.open(MemoryBlobs());
    final images = YugipediaImages(
      files: files,
      client: client,
      throttle: throttle,
    );
    for (final url in [
      ash.faces.single.imageUrl,
      picked.faces.single.imageUrl,
    ]) {
      final bytes = await images.bytes(url);
      final image = img.decodeImage(bytes)!;
      log(
        '  ${url.pathSegments.last} → ${image.width} × ${image.height} px, '
        '${bytes.length ~/ 1024} Ko',
      );
      await images.bytes(url);
    }
    log(
      'Images : 2 demandées deux fois, requêtes : ${client.to(imageHost)} '
      '(${clock.elapsed.inMilliseconds} ms)',
    );
    log(
      'Total : ${client.requests.length} requêtes (API $apiRequests, images '
      '${client.to(imageHost)}) en ${total.elapsed.inSeconds} s ; hôtes : '
      '${client.requests.map((u) => u.host).toSet().toList()}',
    );

    client.close();
    File('refs/multi-jeux/qa/ft118-fumee.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(out.toString(), mode: FileMode.append);
    expect(client.to(imageHost), 2);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
