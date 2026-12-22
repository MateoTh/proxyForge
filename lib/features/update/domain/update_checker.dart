import 'app_version.dart';
import 'ports/release_source.dart';
import 'release_info.dart';

/// Compare la dernière version publiée à la version de l'app (FT-115) et
/// retient son installeur vérifiable (FT-135).
class UpdateChecker {
  const UpdateChecker({required this.source, required this.currentVersion});

  final ReleaseSource source;

  /// Version de l'app, lue dans le bundle (`appVersion`).
  final String currentVersion;

  /// La version publiée si elle est plus récente, sinon `null`. Ne lève
  /// jamais.
  Future<ReleaseInfo?> check() async {
    final local = AppVersion.tryParse(currentVersion);
    if (local == null) return null;
    final PublishedRelease? release;
    try {
      release = await source.latest();
    } on Object {
      return null;
    }
    final remote = release == null ? null : AppVersion.tryParse(release.tag);
    if (remote == null || !(remote > local)) return null;
    final name = installerNameFor(remote);
    InstallerAsset? installer;
    for (final asset in release!.assets) {
      if (asset.name == name) {
        installer = InstallerAsset.from(asset);
        break;
      }
    }
    return ReleaseInfo(version: remote, installer: installer);
  }
}
