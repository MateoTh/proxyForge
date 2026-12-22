import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/domain/ports/installer_downloader.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';
import 'package:proxyforge/features/update/domain/update_record.dart';
import 'package:proxyforge/features/update/presentation/update_cubit.dart';
import 'package:proxyforge/features/update/presentation/update_state.dart';

import '../../../support/update_fakes.dart';

/// FT-135 : mise à jour en un clic — téléchargement, redémarrage, échecs,
/// constat au lancement suivant.
void main() {
  const url = 'https://example.test/setup.exe';
  const v9 = AppVersion(0, 1, 9);

  late FakeInstallerDownloader downloader;
  late FakeInstallerLauncher launcher;
  late FakeUpdateFiles files;
  late FakeAppExit exit;
  late FakeUpdateStore store;
  late FakeUrlOpener opener;

  setUp(() {
    downloader = FakeInstallerDownloader();
    launcher = FakeInstallerLauncher();
    files = FakeUpdateFiles();
    exit = FakeAppExit();
    store = FakeUpdateStore();
    opener = FakeUrlOpener();
  });

  UpdateCubit cubit(
    FakeReleaseSource source, {
    String local = '0.1.8',
    bool installed = true,
  }) => UpdateCubit(
    checker: UpdateChecker(source: source, currentVersion: local),
    store: store,
    opener: opener,
    downloadUrl: url,
    installer: installed
        ? UpdateInstaller(
            downloader: downloader,
            launcher: launcher,
            files: files,
            exit: exit,
          )
        : null,
  );

  FakeReleaseSource withInstaller([String version = '0.1.9']) =>
      FakeReleaseSource.releases([releaseWithInstaller(version)]);

  group('AC-1, AC-2 - disponible', () {
    test(
      'installée, installeur vérifiable : mise à jour automatique',
      () async {
        final c = cubit(withInstaller());
        await c.start();
        expect(c.state, const UpdateAvailable(v9, automatic: true));
        await c.close();
      },
    );

    test('portable : bandeau FT-115 (pas d’automatique)', () async {
      final c = cubit(withInstaller(), installed: false);
      await c.start();
      expect(c.state, const UpdateAvailable(v9));
      await c.close();
    });

    test('Release sans installeur vérifiable : bandeau FT-115', () async {
      final c = cubit(FakeReleaseSource(['v0.1.9']));
      await c.start();
      expect(c.state, const UpdateAvailable(v9));
      await c.close();
    });

    test('portable : update() ne fait rien', () async {
      final c = cubit(withInstaller(), installed: false);
      await c.start();
      await c.update();
      expect(downloader.calls, isEmpty);
      expect(c.state, const UpdateAvailable(v9));
      await c.close();
    });
  });

  group('AC-3 - téléchargement', () {
    test('installeur de la version, dans updates/, puis prêt', () async {
      final c = cubit(withInstaller());
      await c.start();
      final states = <UpdateState>[];
      final sub = c.stream.listen(states.add);
      await c.update();
      await Future<void>.delayed(Duration.zero);
      expect(states, [const UpdateDownloading(v9, 0), const UpdateReady(v9)]);
      final (asset, file) = downloader.calls.single;
      expect(asset.name, 'proxyforge-0.1.9-windows-setup.exe');
      expect(asset.sha256, fakeSha);
      expect(file.path, '/support/updates/proxyforge-0.1.9-windows-setup.exe');
      await sub.cancel();
      await c.close();
    });

    test('progression en pourcentage entier, sans doublon', () async {
      downloader.hold = true;
      final c = cubit(withInstaller());
      await c.start();
      final states = <UpdateState>[];
      final sub = c.stream.listen(states.add);
      final run = c.update();
      await Future<void>.delayed(Duration.zero);
      for (final p in [0.001, 0.004, 0.42, 0.421, 0.999, 1.0]) {
        downloader.progress(p);
      }
      downloader.finish();
      await run;
      await Future<void>.delayed(Duration.zero);
      expect(states, [
        const UpdateDownloading(v9, 0),
        const UpdateDownloading(v9, 42),
        const UpdateDownloading(v9, 99),
        const UpdateDownloading(v9, 100),
        const UpdateReady(v9),
      ]);
      await sub.cancel();
      await c.close();
    });

    test('annuler : retour à « disponible », rien de lancé', () async {
      downloader.hold = true;
      final c = cubit(withInstaller());
      await c.start();
      final run = c.update();
      await Future<void>.delayed(Duration.zero);
      expect(c.state, const UpdateDownloading(v9, 0));
      c.cancel();
      await run;
      expect(c.state, const UpdateAvailable(v9, automatic: true));
      expect(launcher.launched, isEmpty);
      await c.close();
    });

    test('un second clic pendant le téléchargement ne relance rien', () async {
      downloader.hold = true;
      final c = cubit(withInstaller());
      await c.start();
      final run = c.update();
      await Future<void>.delayed(Duration.zero);
      await c.update();
      expect(downloader.calls, hasLength(1));
      downloader.finish();
      await run;
      await c.close();
    });

    test('pendant le téléchargement, la recherche du lendemain ne change '
        'pas l’état', () async {
      downloader.hold = true;
      final source = FakeReleaseSource.releases([
        releaseWithInstaller('0.1.9'),
        releaseWithInstaller('0.1.10'),
      ]);
      final c = cubit(source);
      await c.start();
      final run = c.update();
      await Future<void>.delayed(Duration.zero);
      await c.recheck();
      expect(c.state, const UpdateDownloading(v9, 0));
      downloader.finish();
      await run;
      expect(c.state, const UpdateReady(v9));
      await c.close();
    });
  });

  group('AC-4 - échec du téléchargement', () {
    for (final failure in [
      InstallerDownloadFailure.network,
      InstallerDownloadFailure.status,
      InstallerDownloadFailure.size,
      InstallerDownloadFailure.checksum,
      InstallerDownloadFailure.disk,
    ]) {
      test('$failure : échec, réessayable, jamais lancé', () async {
        downloader.failure = failure;
        final c = cubit(withInstaller());
        await c.start();
        await c.update();
        expect(c.state, const UpdateFailed(v9, canRetry: true));
        expect(launcher.launched, isEmpty);
        expect(exit.exits, 0);
        await c.close();
      });
    }

    test('réessayer : nouveau téléchargement, puis prêt', () async {
      downloader.failure = InstallerDownloadFailure.network;
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      downloader.failure = null;
      await c.update();
      expect(downloader.calls, hasLength(2));
      expect(c.state, const UpdateReady(v9));
      await c.close();
    });

    test('le lien manuel reste proposé', () async {
      downloader.failure = InstallerDownloadFailure.checksum;
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      await c.download();
      expect(opener.opened, [url]);
      await c.close();
    });

    test('un échec de téléchargement n’est pas compté comme installation '
        'ratée', () async {
      downloader.failure = InstallerDownloadFailure.network;
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      await c.update();
      await c.update();
      expect(c.state, const UpdateFailed(v9, canRetry: true));
      expect(store.record.pending, isNull);
      await c.close();
    });
  });

  group('AC-5 - redémarrer', () {
    Future<UpdateCubit> ready() async {
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      expect(c.state, const UpdateReady(v9));
      return c;
    }

    test('mise à jour en cours notée, installeur lancé en silencieux, puis '
        'l’app se ferme', () async {
      store.record = const UpdateRecord(dismissed: '0.1.5');
      final c = await ready();
      await c.restart();
      expect(
        store.record,
        const UpdateRecord(dismissed: '0.1.5', pending: '0.1.9', attempts: 1),
      );
      final (exe, args) = launcher.launched.single;
      expect(exe, '/support/updates/proxyforge-0.1.9-windows-setup.exe');
      expect(args, [
        '/VERYSILENT',
        '/SUPPRESSMSGBOXES',
        '/NORESTART',
        '/CLOSEAPPLICATIONS',
        '/RELAUNCH=1',
        '/LOG=/support/updates/install-0.1.9.log',
      ]);
      expect(exit.exits, 1);
      await c.close();
    });

    test('la mise à jour en cours est notée avant le lancement', () async {
      final c = await ready();
      store.failSave = true;
      await c.restart();
      expect(
        launcher.launched,
        hasLength(1),
        reason: 'une écriture impossible n’empêche pas la mise à jour',
      );
      expect(exit.exits, 1);
      await c.close();
    });

    test(
      'installeur qui ne démarre pas : l’app reste, échec, rien de noté',
      () async {
        store.record = const UpdateRecord(dismissed: '0.1.5');
        final c = await ready();
        launcher.fail = true;
        await c.restart();
        expect(exit.exits, 0);
        expect(c.state, const UpdateFailed(v9, canRetry: true));
        expect(store.record, const UpdateRecord(dismissed: '0.1.5'));
        await c.close();
      },
    );

    test('redémarrer hors de l’état « prêt » : rien', () async {
      final c = cubit(withInstaller());
      await c.start();
      await c.restart();
      expect(launcher.launched, isEmpty);
      expect(exit.exits, 0);
      await c.close();
    });

    test('deuxième essai pour la même version : attempts = 2', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      await c.restart();
      expect(store.record.attempts, 2);
      await c.close();
    });

    test('essai pour une autre version : attempts repart à 1', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller('0.1.10'));
      await c.start();
      await c.update();
      await c.restart();
      expect(store.record.pending, '0.1.10');
      expect(store.record.attempts, 1);
      await c.close();
    });
  });

  group('AC-7 - lancement suivant', () {
    test('nouvelle version : « à jour », fichiers effacés, plus rien en '
        'cours', () async {
      store.record = const UpdateRecord(
        dismissed: '0.1.5',
        pending: '0.1.9',
        attempts: 1,
      );
      final c = cubit(withInstaller(), local: '0.1.9');
      await c.start();
      expect(c.state, const UpdateDone(v9));
      expect(files.clears, 1);
      expect(store.record, const UpdateRecord(dismissed: '0.1.5'));
      await c.close();
    });

    test('« à jour » puis fermé : plus de bandeau', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller(), local: '0.1.9');
      await c.start();
      c.acknowledge();
      expect(c.state, const UpdateIdle());
      await c.close();
    });

    test('« à jour » puis fermé, une version plus récente existe : '
        'disponible', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller('0.1.10'), local: '0.1.9');
      await c.start();
      expect(c.state, const UpdateDone(v9));
      c.acknowledge();
      expect(
        c.state,
        const UpdateAvailable(AppVersion(0, 1, 10), automatic: true),
      );
      await c.close();
    });

    test('toujours l’ancienne version : échec constaté, réessayable', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller());
      await c.start();
      expect(c.state, const UpdateFailed(v9, atLaunch: true, canRetry: true));
      expect(files.clears, 0, reason: 'le journal est gardé');
      await c.close();
    });

    test('deux installations ratées : lien manuel seul', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 2);
      final c = cubit(withInstaller());
      await c.start();
      expect(c.state, const UpdateFailed(v9, atLaunch: true, canRetry: false));
      await c.update();
      expect(downloader.calls, isEmpty);
      await c.download();
      expect(opener.opened, [url]);
      await c.close();
    });

    test('échec constaté, réessayer : télécharge la version publiée', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      expect(c.state, const UpdateReady(v9));
      await c.close();
    });

    test('échec constaté, recherche en échec : pas de réessai possible, '
        'lien manuel', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(FakeReleaseSource(const [], error: true));
      await c.start();
      expect(c.state, const UpdateFailed(v9, atLaunch: true, canRetry: false));
      await c.update();
      expect(downloader.calls, isEmpty);
      await c.close();
    });

    test('version en cours illisible : ignorée', () async {
      store.record = const UpdateRecord(pending: 'nightly', attempts: 1);
      final c = cubit(withInstaller());
      await c.start();
      expect(c.state, const UpdateAvailable(v9, automatic: true));
      await c.close();
    });

    test('« à jour » : la croix « ignorer » ne s’applique pas', () async {
      store.record = const UpdateRecord(pending: '0.1.9', attempts: 1);
      final c = cubit(withInstaller(), local: '0.1.9');
      await c.start();
      await c.dismiss();
      expect(c.state, const UpdateDone(v9));
      await c.close();
    });
  });

  group('AC-9 - Masquer', () {
    test('échec de la session : plus de bandeau, rien de noté', () async {
      downloader.failure = InstallerDownloadFailure.network;
      final c = cubit(withInstaller());
      await c.start();
      await c.update();
      final saved = store.saved.length;
      c.acknowledge();
      expect(c.state, const UpdateIdle());
      expect(store.saved, hasLength(saved));
      await c.close();
    });

    test('échec constaté au lancement : plus de bandeau, ni aux lancements '
        'suivants', () async {
      store.record = const UpdateRecord(
        dismissed: '0.1.5',
        pending: '0.1.9',
        attempts: 2,
      );
      final c = cubit(withInstaller());
      await c.start();
      c.acknowledge();
      await Future<void>.delayed(Duration.zero);
      expect(c.state, const UpdateIdle());
      expect(store.record, const UpdateRecord(dismissed: '0.1.5'));
      await c.close();
    });

    test('« Masquer » ne s’applique ni à « disponible » ni au '
        'téléchargement', () async {
      final c = cubit(withInstaller());
      await c.start();
      c.acknowledge();
      expect(c.state, const UpdateAvailable(v9, automatic: true));
      await c.close();
    });
  });

  test('fermer le cubit pendant un téléchargement l’annule', () async {
    downloader.hold = true;
    final c = cubit(withInstaller());
    await c.start();
    final run = c.update();
    await Future<void>.delayed(Duration.zero);
    await c.close();
    await run;
    expect(launcher.launched, isEmpty);
  });
}
