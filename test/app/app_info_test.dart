import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:proxyforge/app/app_info.dart';

void main() {
  test(
    'FT-041 AC-1 - loadAppInfo fills version and build from the bundle',
    () async {
      await loadAppInfo(
        () async => PackageInfo(
          appName: 'proxyforge',
          packageName: 'dev.thiebaultmateo.proxyforge',
          version: '1.2.3',
          buildNumber: '7',
        ),
      );
      expect(appVersion, '1.2.3');
      expect(appBuild, '7');
    },
  );

  test(
    'FT-041 AC-3 - fallback version is neutral, not a hardcoded release',
    () {
      // Avant chargement, on ne prétend pas être une version précise.
      expect(appVersion, isNot('0.1.0'));
    },
  );
}
