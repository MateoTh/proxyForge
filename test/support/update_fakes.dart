import 'dart:async';
import 'dart:io';

import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/domain/ports/app_exit.dart';
import 'package:proxyforge/features/update/domain/ports/installer_downloader.dart';
import 'package:proxyforge/features/update/domain/ports/installer_launcher.dart';
import 'package:proxyforge/features/update/domain/ports/release_source.dart';
import 'package:proxyforge/features/update/domain/ports/update_files.dart';
import 'package:proxyforge/features/update/domain/ports/update_store.dart';
import 'package:proxyforge/features/update/domain/ports/url_opener.dart';
import 'package:proxyforge/features/update/domain/release_info.dart';
import 'package:proxyforge/features/update/domain/update_record.dart';

/// Empreinte d'essai (64 chiffres hexadécimaux).
const String fakeSha =
    'b11e959b42f954404bcf718c4c498fdd1427f74262200a55576505ec9ec6097f';

/// FT-135 : l'installeur de [version] tel que publié sur GitHub.
ReleaseAsset installerAssetFor(
  String version, {
  String? sha256 = fakeSha,
  int size = 1000,
  String? url,
}) => ReleaseAsset(
  name: 'proxyforge-$version-windows-setup.exe',
  url: Uri.parse(
    url ??
        'https://github.com/MateoTh/proxyForge/releases/download/v$version/'
            'proxyforge-$version-windows-setup.exe',
  ),
  size: size,
  sha256: sha256,
);

/// Release `v<version>` avec son installeur (FT-135).
PublishedRelease releaseWithInstaller(String version) =>
    PublishedRelease(tag: 'v$version', assets: [installerAssetFor(version)]);

/// FT-115 : source de version simulée. [tags] est lu à chaque appel (le
/// dernier reste) ; [error] fait lever la source ; [never] ne répond jamais.
/// FT-135 : [FakeReleaseSource.releases] donne des Releases complètes ; les
/// tags seuls n'ont aucun fichier.
class FakeReleaseSource implements ReleaseSource {
  FakeReleaseSource(
    List<String?> tags, {
    this.error = false,
    this.never = false,
  }) : releases = [
         for (final tag in tags)
           tag == null ? null : PublishedRelease(tag: tag, assets: const []),
       ];

  FakeReleaseSource.releases(this.releases) : error = false, never = false;

  final List<PublishedRelease?> releases;
  final bool error;
  final bool never;
  int calls = 0;

  @override
  Future<PublishedRelease?> latest() {
    calls++;
    if (never) return Completer<PublishedRelease?>().future;
    if (error) return Future.error(StateError('offline'));
    if (releases.isEmpty) return Future.value();
    return Future.value(releases[(calls - 1).clamp(0, releases.length - 1)]);
  }
}

/// FT-115 / FT-135 : `update.json` simulé.
class FakeUpdateStore implements UpdateStore {
  FakeUpdateStore([String? dismissed])
    : record = UpdateRecord(dismissed: dismissed);

  FakeUpdateStore.record(this.record);

  UpdateRecord record;
  bool failLoad = false;
  bool failSave = false;
  final List<UpdateRecord> saved = [];

  @override
  Future<UpdateRecord> load() async {
    if (failLoad) throw StateError('disk');
    return record;
  }

  @override
  Future<void> save(UpdateRecord value) async {
    if (failSave) throw StateError('disk');
    saved.add(value);
    record = value;
  }
}

class FakeUrlOpener implements UrlOpener {
  final List<String> opened = [];

  @override
  Future<void> open(String url) async => opened.add(url);
}

/// FT-135 : téléchargement simulé. [failure] le fait échouer ; [hold] le
/// garde ouvert jusqu'à [finish] (pour la progression et l'annulation).
class FakeInstallerDownloader implements InstallerDownloader {
  FakeInstallerDownloader({this.failure, this.hold = false});

  InstallerDownloadFailure? failure;
  bool hold;
  final List<(InstallerAsset, File)> calls = [];
  void Function(double)? _progress;
  Completer<void>? _gate;

  /// Émet une progression pendant un téléchargement retenu.
  void progress(double value) => _progress?.call(value);

  /// Termine un téléchargement retenu.
  void finish() => _gate?.complete();

  @override
  Future<void> download(
    InstallerAsset asset,
    File destination, {
    void Function(double progress)? onProgress,
    DownloadCancel? cancel,
  }) async {
    calls.add((asset, destination));
    _progress = onProgress;
    if (hold) {
      final gate = _gate = Completer<void>();
      await Future.any([gate.future, ?cancel?.whenCancelled]);
      if (cancel?.isCancelled ?? false) {
        throw const InstallerDownloadException(
          InstallerDownloadFailure.cancelled,
        );
      }
    }
    final f = failure;
    if (f != null) throw InstallerDownloadException(f);
  }
}

class FakeInstallerLauncher implements InstallerLauncher {
  FakeInstallerLauncher({this.fail = false});

  bool fail;
  final List<(String, List<String>)> launched = [];

  @override
  Future<void> launch(String executable, List<String> arguments) async {
    if (fail) throw const ProcessException('setup.exe', [], 'refused');
    launched.add((executable, arguments));
  }
}

class FakeUpdateFiles implements UpdateFiles {
  FakeUpdateFiles([this.root = '/support']);

  final String root;
  int clears = 0;

  @override
  Future<File> installerFor(AppVersion version) async =>
      File('$root/updates/proxyforge-$version-windows-setup.exe');

  @override
  Future<String> logPathFor(AppVersion version) async =>
      '$root/updates/install-$version.log';

  @override
  Future<void> clear() async => clears++;
}

class FakeAppExit implements AppExit {
  int exits = 0;

  @override
  void exit() => exits++;
}
