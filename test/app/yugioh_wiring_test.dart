import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/app/kept_thumbnail.dart';
import 'package:proxyforge/app/yugioh_wiring.dart';
import 'package:proxyforge/features/forge/data/disk_image_cache.dart';
import 'package:proxyforge/features/forge/data/yugioh/kept_image_store.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/presentation/games/yugioh.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';

final _small = Uri.parse(
  'https://images.ygoprodeck.com/images/cards_small/14558127.jpg',
);
final _large = Uri.parse(
  'https://images.ygoprodeck.com/images/cards/14558127.jpg',
);

final List<int> _jpeg = img.encodeJpg(
  img.Image(width: 27, height: 39)..clear(img.ColorRgb8(92, 97, 124)),
);

/// FT-118 AC-6 et AC-7 : le câblage desktop et mobile de Yu-Gi-Oh! — le jeu,
/// le magasin d'images et les vignettes qui le lisent.
void main() {
  late Directory dir;
  late List<Uri> requests;
  late http.Client client;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_ygo_');
    requests = [];
    client = MockClient((r) async {
      requests.add(r.url);
      return http.Response.bytes(_jpeg, 200);
    });
  });
  tearDown(() {
    thumbnailHosts.clear();
    dir.deleteSync(recursive: true);
  });

  test('the store lives under the cache root, in ygoprodeck/', () {
    final wiring = wireYugioh(client: client, cacheRoot: dir.path);
    expect(wiring.store.directory.path, '${dir.path}/ygoprodeck');
    expect(wiring.game().id, GameId.yugioh);
    expect(wiring.game().sourceHost, 'db.ygoprodeck.com');
  });

  test('without the wiring, thumbnails are unchanged', () {
    expect(thumbnailHosts, isEmpty);
    expect(
      cardThumbnail(Uri.parse('https://cards.scryfall.io/a.jpg')),
      isA<NetworkImage>(),
    );
  });

  test('thumbnails of the kept host never go through NetworkImage', () {
    wireYugioh(client: client, cacheRoot: dir.path);
    for (final url in [_small, _large, ...yugiohShowcase.map((c) => c.image)]) {
      expect(cardThumbnail(url), isA<KeptImage>(), reason: '$url');
    }
    expect(
      cardThumbnail(Uri.parse('https://cards.scryfall.io/a.jpg')),
      isA<NetworkImage>(),
    );
    expect(cardThumbnail(_small), cardThumbnail(_small));
    expect(cardThumbnail(_small), isNot(cardThumbnail(_large)));
    expect(requests, isEmpty, reason: 'nothing is asked before it is shown');
  });

  testWidgets('shown twice, zoomed, then forged: one request per URL', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final wiring = wireYugioh(client: client, cacheRoot: dir.path);

      Future<Size> show(Uri url) {
        final done = Completer<Size>();
        final stream = cardThumbnail(url).resolve(ImageConfiguration.empty);
        stream.addListener(
          ImageStreamListener(
            (info, _) => done.complete(
              Size(info.image.width.toDouble(), info.image.height.toDouble()),
            ),
            onError: (e, _) => done.completeError(e),
          ),
        );
        return done.future;
      }

      // L'Aperçu (vignette), deux fois ; hors du cache d'images de Flutter.
      expect(await show(_small), const Size(27, 39));
      imageCache.clear();
      expect(await show(_small), const Size(27, 39));
      // La vue grande carte.
      expect(await show(_large), const Size(27, 39));
      // La forge : même image que la grande carte.
      final forge = DiskImageCache(
        directory: Directory('${dir.path}/scryfall'),
        client: client,
        kept: wiring.store,
      );
      final image = await forge.fetch(
        const CardKey('ygoprodeck_ygo-14558127'),
        CardFace(side: FaceSide.front, imageUrl: _large),
      );
      expect(img.decodePng(File(image.path).readAsBytesSync())!.width, 27);
      expect(requests, [_small, _large]);

      // Relance : nouveau câblage sur le même dossier.
      imageCache.clear();
      thumbnailHosts.clear();
      wireYugioh(client: client, cacheRoot: dir.path);
      expect(await show(_small), const Size(27, 39));
      expect(await show(_large), const Size(27, 39));
      expect(requests, hasLength(2));
    });
  });

  testWidgets('an image that cannot be fetched is an image error', (
    tester,
  ) async {
    await tester.runAsync(() async {
      wireYugioh(
        client: MockClient((_) async => http.Response('', 404)),
        cacheRoot: dir.path,
      );
      final failed = Completer<Object>();
      cardThumbnail(_small)
          .resolve(ImageConfiguration.empty)
          .addListener(
            ImageStreamListener(
              (_, _) {},
              onError: (e, _) => failed.complete(e),
            ),
          );
      expect(await failed.future, isNotNull);
    });
  });

  test('the store type is the one of the data layer', () {
    expect(
      wireYugioh(client: client, cacheRoot: dir.path).store,
      isA<KeptImageStore>(),
    );
  });
}
