import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/domain/release_info.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';

import '../../../support/update_fakes.dart';

/// FT-115 AC-1, AC-2 : la version publiée est-elle plus récente ?
/// FT-135 AC-1 : avec l'installeur vérifiable de cette version.
void main() {
  Future<AppVersion?> check(String local, String? remote) async =>
      (await UpdateChecker(
        source: FakeReleaseSource([remote]),
        currentVersion: local,
      ).check())?.version;

  Future<ReleaseInfo?> info(String local, PublishedRelease? release) =>
      UpdateChecker(
        source: FakeReleaseSource.releases([release]),
        currentVersion: local,
      ).check();

  test('AC-1 - 0.1.10 est plus récent que 0.1.9', () async {
    expect(await check('0.1.9', 'v0.1.10'), const AppVersion(0, 1, 10));
  });

  test('AC-1 - tag mal formé', () async {
    expect(await check('0.1.2', 'nightly'), isNull);
    expect(await check('0.1.2', 'v0.2'), isNull);
  });

  test('AC-2 - version plus récente', () async {
    expect(await check('0.1.2', 'v0.1.3'), const AppVersion(0, 1, 3));
  });

  test('AC-2 - version identique', () async {
    expect(await check('0.1.2', 'v0.1.2'), isNull);
  });

  test('AC-2 - version locale plus récente', () async {
    expect(await check('0.2.0', 'v0.1.2'), isNull);
  });

  test('version locale mal formée (repli « — ») : rien', () async {
    expect(await check('—', 'v9.9.9'), isNull);
  });

  test('pas de version publiée : rien', () async {
    expect(await check('0.1.2', null), isNull);
  });

  test('une source qui lève ne fait rien sortir', () async {
    final checker = UpdateChecker(
      source: FakeReleaseSource(const [], error: true),
      currentVersion: '0.1.2',
    );
    expect(await checker.check(), isNull);
  });

  group('FT-135 AC-1 - installeur de la version trouvée', () {
    test('trouvé par son nom versionné, avec taille et empreinte', () async {
      final found = await info(
        '0.1.8',
        PublishedRelease(
          tag: 'v0.1.9',
          assets: [
            ReleaseAsset(
              name: 'proxyforge-windows-setup.exe',
              url: Uri.parse(
                'https://github.com/MateoTh/proxyForge/releases/download/'
                'v0.1.9/proxyforge-windows-setup.exe',
              ),
              size: 1000,
              sha256: fakeSha,
            ),
            installerAssetFor('0.1.9', size: 57096719),
            ReleaseAsset(
              name: 'proxyforge-0.1.9-windows.zip',
              url: Uri.parse(
                'https://github.com/x/proxyforge-0.1.9-windows.zip',
              ),
              size: 1000,
              sha256: fakeSha,
            ),
          ],
        ),
      );
      expect(found?.version, const AppVersion(0, 1, 9));
      expect(
        found?.installer,
        InstallerAsset(
          name: 'proxyforge-0.1.9-windows-setup.exe',
          url: Uri.parse(
            'https://github.com/MateoTh/proxyForge/releases/download/'
            'v0.1.9/proxyforge-0.1.9-windows-setup.exe',
          ),
          size: 57096719,
          sha256: fakeSha,
        ),
      );
    });

    test('pas de fichier : version annoncée, sans installeur', () async {
      final found = await info(
        '0.1.8',
        const PublishedRelease(tag: 'v0.1.9', assets: []),
      );
      expect(found?.version, const AppVersion(0, 1, 9));
      expect(found?.installer, isNull);
    });

    test("l'installeur d'une autre version ne compte pas", () async {
      final found = await info(
        '0.1.8',
        PublishedRelease(tag: 'v0.1.9', assets: [installerAssetFor('0.1.8')]),
      );
      expect(found?.installer, isNull);
    });

    test('sans empreinte : pas d’installeur', () async {
      final found = await info(
        '0.1.8',
        PublishedRelease(
          tag: 'v0.1.9',
          assets: [installerAssetFor('0.1.9', sha256: null)],
        ),
      );
      expect(found?.version, const AppVersion(0, 1, 9));
      expect(found?.installer, isNull);
    });

    for (final size in [0, -1]) {
      test('taille $size : pas d’installeur', () async {
        final found = await info(
          '0.1.8',
          PublishedRelease(
            tag: 'v0.1.9',
            assets: [installerAssetFor('0.1.9', size: size)],
          ),
        );
        expect(found?.installer, isNull);
      });
    }

    for (final url in [
      'http://github.com/MateoTh/proxyForge/releases/download/v0.1.9/x.exe',
      'https://example.com/proxyforge-0.1.9-windows-setup.exe',
      'https://github.com.example.com/x.exe',
    ]) {
      test('adresse refusée ($url) : pas d’installeur', () async {
        final found = await info(
          '0.1.8',
          PublishedRelease(
            tag: 'v0.1.9',
            assets: [installerAssetFor('0.1.9', url: url)],
          ),
        );
        expect(found?.installer, isNull);
      });
    }

    test('version identique : rien, même avec un installeur', () async {
      expect(await info('0.1.9', releaseWithInstaller('0.1.9')), isNull);
    });
  });

  test('FT-135 - nom de l’installeur versionné', () {
    expect(
      installerNameFor(const AppVersion(0, 1, 9)),
      'proxyforge-0.1.9-windows-setup.exe',
    );
  });
}
