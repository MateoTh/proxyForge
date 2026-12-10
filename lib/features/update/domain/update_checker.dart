import 'app_version.dart';
import 'ports/release_source.dart';

/// Compare la dernière version publiée à la version de l'app (FT-115).
class UpdateChecker {
  const UpdateChecker({required this.source, required this.currentVersion});

  final ReleaseSource source;

  /// Version de l'app, lue dans le bundle (`appVersion`).
  final String currentVersion;

  /// La version publiée si elle est plus récente, sinon `null`. Ne lève
  /// jamais.
  Future<AppVersion?> check() => throw UnimplementedError();
}
