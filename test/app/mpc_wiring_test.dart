import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:proxyforge/app/app_info.dart';
import 'package:proxyforge/app/mpc_wiring.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/data/magic/magic_game.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_game.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_art.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart'
    show thumbnailHosts;

/// FT-138 AC-1 : le catalogue n'existe que pour Magic, sur desktop et mobile
/// hors store.
void main() {
  final never = MockClient((r) async => fail('requête inattendue : ${r.url}'));
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_mpcw_'));
  tearDown(() {
    thumbnailHosts.remove(MpcArt.host);
    dir.deleteSync(recursive: true);
  });

  test('desktop and mobile: the catalog, its images, its thumbnails', () {
    final mpc = wireMpc(client: never, cacheRoot: dir.path, storeBuild: false)!;
    final game = magicGame(
      gateway: HttpScryfallGateway(client: never),
      mpc: mpc.support,
    );
    expect(game.mpc, isNotNull);
    expect(thumbnailHosts, contains(MpcArt.host));
    expect(mpc.inspectors, hasLength(2));
  });

  test('a store build: nothing', () {
    expect(
      wireMpc(client: never, cacheRoot: dir.path, storeBuild: true),
      isNull,
    );
    expect(thumbnailHosts, isNot(contains(MpcArt.host)));
  });

  test('Magic without wiring (the website) and the other games: nothing', () {
    expect(magicGame(gateway: HttpScryfallGateway(client: never)).mpc, isNull);
    expect(
      riftboundGame(catalog: () async => throw StateError('non lu')).mpc,
      isNull,
    );
  });

  test('only the desktop and mobile roots wire it, and only for Magic', () {
    String source(String f) => File('lib/app/$f.dart').readAsStringSync();
    for (final root in ['composition_root', 'mobile_composition_root']) {
      expect(source(root), contains('wireMpc('), reason: root);
      expect(
        RegExp('mpc: mpc\\?\\.support').allMatches(source(root)),
        hasLength(1),
        reason: root,
      );
    }
    expect(
      source('mobile_composition_root'),
      contains('storeBuild: proxyforgeStoreBuild'),
    );
    expect(source('web_composition_root'), isNot(contains('mpc')));
  });

  test('AC-9: the User-Agent is the app and its version', () {
    final before = appVersion;
    addTearDown(() => appVersion = before);
    appVersion = '0.1.9';
    expect(mpcUserAgent(), 'proxyforge/0.1.9');
    appVersion = '—';
    expect(mpcUserAgent(), 'proxyforge');
  });
}
