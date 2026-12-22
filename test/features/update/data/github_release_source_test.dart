import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/update/data/github_release_source.dart';
import 'package:proxyforge/features/update/domain/release_info.dart';

/// FT-115 AC-3 : `releases/latest` de GitHub, client HTTP injecté.
/// FT-135 AC-1 : fichiers de la Release, taille et empreinte `digest`.
void main() {
  String release({
    Object? tag = 'v0.1.3',
    bool prerelease = false,
    bool draft = false,
    Object? assets,
  }) => jsonEncode({
    'tag_name': ?tag,
    'name': 'proxyforge v0.1.3',
    'prerelease': prerelease,
    'draft': draft,
    'assets': ?assets,
  });

  Future<String?> tagFor(
    Future<http.Response> Function(http.Request) handler, {
    Duration timeout = const Duration(seconds: 10),
  }) async => (await GithubReleaseSource(
    client: MockClient(handler),
    timeout: timeout,
  ).latest())?.tag;

  Future<List<ReleaseAsset>?> assetsFor(Object? assets) async =>
      (await GithubReleaseSource(
        client: MockClient(
          (_) async => http.Response(release(assets: assets), 200),
        ),
      ).latest())?.assets;

  const sha =
      'b11e959b42f954404bcf718c4c498fdd1427f74262200a55576505ec9ec6097f';
  Map<String, Object?> asset({
    Object? name = 'proxyforge-0.1.8-windows-setup.exe',
    Object? size = 57096719,
    Object? digest = 'sha256:$sha',
    Object? url =
        'https://github.com/MateoTh/proxyForge/releases/download/v0.1.8/'
        'proxyforge-0.1.8-windows-setup.exe',
  }) => {
    'name': ?name,
    'size': ?size,
    'digest': ?digest,
    'browser_download_url': ?url,
    'content_type': 'application/x-msdownload',
  };

  test('AC-3 - lit tag_name par un GET sur releases/latest', () async {
    final requests = <http.Request>[];
    final tag = await tagFor((request) async {
      requests.add(request);
      return http.Response(release(), 200);
    });
    expect(tag, 'v0.1.3');
    expect(requests, hasLength(1));
    expect(requests.single.method, 'GET');
    expect(
      requests.single.url.toString(),
      'https://api.github.com/repos/MateoTh/proxyForge/releases/latest',
    );
  });

  test('AC-3 - pré-version ignorée', () async {
    expect(
      await tagFor((_) async => http.Response(release(prerelease: true), 200)),
      isNull,
    );
  });

  test('AC-3 - brouillon ignoré', () async {
    expect(
      await tagFor((_) async => http.Response(release(draft: true), 200)),
      isNull,
    );
  });

  for (final status in [403, 404, 500, 502]) {
    test('AC-3 - statut $status (limite atteinte, absent, panne)', () async {
      expect(
        await tagFor((_) async => http.Response(release(), status)),
        isNull,
      );
    });
  }

  for (final body in [
    'not json',
    '[]',
    '"v0.1.3"',
    jsonEncode({'name': 'x'}),
    jsonEncode({'tag_name': 3}),
    jsonEncode({'tag_name': null}),
  ]) {
    test('AC-3 - réponse inattendue : $body', () async {
      expect(await tagFor((_) async => http.Response(body, 200)), isNull);
    });
  }

  test('AC-3 - hors ligne', () async {
    expect(
      await tagFor((_) async => throw const SocketException('offline')),
      isNull,
    );
    expect(
      await tagFor((_) async => throw http.ClientException('offline')),
      isNull,
    );
  });

  test('AC-3 - délai dépassé', () async {
    final tag = await tagFor(
      (_) => Completer<http.Response>().future,
      timeout: const Duration(milliseconds: 10),
    );
    expect(tag, isNull);
  });

  test('délai par défaut : 10 s', () {
    expect(
      GithubReleaseSource(
        client: MockClient((_) async => http.Response('', 200)),
      ).timeout,
      const Duration(seconds: 10),
    );
  });

  group('FT-135 AC-1 - fichiers de la Release', () {
    test('nom, adresse, taille et empreinte lus', () async {
      expect(await assetsFor([asset()]), [
        ReleaseAsset(
          name: 'proxyforge-0.1.8-windows-setup.exe',
          url: Uri.parse(
            'https://github.com/MateoTh/proxyForge/releases/download/v0.1.8/'
            'proxyforge-0.1.8-windows-setup.exe',
          ),
          size: 57096719,
          sha256: sha,
        ),
      ]);
    });

    test('empreinte en majuscules : ramenée en minuscules', () async {
      final assets = await assetsFor([
        asset(digest: 'sha256:${sha.toUpperCase()}'),
      ]);
      expect(assets!.single.sha256, sha);
    });

    for (final digest in <Object?>[
      null,
      'sha512:$sha',
      'sha256:',
      'sha256:${sha.substring(1)}',
      'sha256:${sha.replaceRange(0, 1, 'z')}',
      sha,
      3,
    ]) {
      test('empreinte absente ou illisible ($digest) : sha256 nul', () async {
        final assets = await assetsFor([asset(digest: digest)]);
        expect(assets!.single.sha256, isNull);
        expect(assets.single.name, 'proxyforge-0.1.8-windows-setup.exe');
      });
    }

    for (final bad in <Map<String, Object?>>[
      asset(name: null),
      asset(name: 3),
      asset(size: null),
      asset(size: '57096719'),
      asset(url: null),
      asset(url: 'pas une adresse ::'),
    ]) {
      test('fichier incomplet ignoré : $bad', () async {
        expect(await assetsFor([bad, asset()]), hasLength(1));
      });
    }

    for (final assets in <Object?>[
      null,
      'x',
      3,
      <Object?>[],
      <Object?>[1],
    ]) {
      test(
        'liste absente ou illisible ($assets) : aucun fichier, tag lu',
        () async {
          expect(await assetsFor(assets), isEmpty);
        },
      );
    }
  });
}
