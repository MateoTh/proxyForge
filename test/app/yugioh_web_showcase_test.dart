import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/app/kept_thumbnail.dart';
import 'package:proxyforge/app/web_composition_root.dart';
import 'package:proxyforge/app/web_thumbnail.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/presentation/games/yugioh.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';

import '../support/web_fakes.dart';

/// FT-127 : la planche d'exemple de Yu-Gi-Oh! sur le web. Ses vignettes
/// 300 px de `img.yugipedia.com` passent par le cache de la visite (et son
/// cadenceur, une requête toutes les 1 100 ms) : jamais par leur URL.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(thumbnailHosts.clear);

  const png = [0x89, 0x50, 0x4E, 0x47, 1, 2, 3];

  /// Un hôte d'images qui sert [png], sauf les URL de [refused] (404).
  ({List<Uri> asked, http.Client client}) host({Set<Uri> refused = const {}}) {
    final asked = <Uri>[];
    final client = MockClient((request) async {
      asked.add(request.url);
      if (refused.contains(request.url)) return http.Response('', 404);
      return http.Response.bytes(png, 200);
    });
    return (asked: asked, client: client);
  }

  test(
    'AC-2 - the eight thumbnails come from the cache of the visit, once',
    () async {
      final h = host();
      final root = await buildWebForgeCubit(
        browser: fakeBindings(),
        client: h.client,
      );
      addTearDown(root.cubit.close);
      final thumbnail = webThumbnail(root.files);
      final urls = [for (final c in yugiohWebShowcase) c.image];
      expect(urls, hasLength(8));

      for (final url in urls) {
        final provider = thumbnail(url);
        expect(provider, isA<KeptImage>(), reason: '$url');
        expect(await (provider as KeptImage).load(url), png);
      }
      expect(h.asked, urls, reason: 'only the eight, one request each');
      expect(h.asked.where((u) => u.host == 'yugipedia.com'), isEmpty);

      // Revenir à la planche dans la même visite ne redemande rien.
      for (final url in urls) {
        await (thumbnail(url) as KeptImage).load(url);
      }
      expect(h.asked, hasLength(8));
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );

  test(
    'AC-3 - a refused thumbnail fails alone, and is not asked again',
    () async {
      final veiler = yugiohWebShowcase
          .firstWhere((c) => c.name == 'Effect Veiler')
          .image;
      final ash = yugiohWebShowcase
          .firstWhere((c) => c.name == 'Ash Blossom & Joyous Spring')
          .image;
      final h = host(refused: {veiler});
      final root = await buildWebForgeCubit(
        browser: fakeBindings(),
        client: h.client,
      );
      addTearDown(root.cubit.close);
      final thumbnail = webThumbnail(root.files);

      final refused = thumbnail(veiler) as KeptImage;
      await expectLater(refused.load(veiler), throwsA(isA<SourceRejected>()));
      expect(await (thumbnail(ash) as KeptImage).load(ash), png);
      await expectLater(refused.load(veiler), throwsA(isA<SourceRejected>()));
      expect(h.asked, [veiler, ash]);
    },
  );
}
