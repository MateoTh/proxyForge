import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/platform.dart';

/// EN-001 AC-5 : `main` choisit la racine mobile pour iOS et Android, la
/// racine desktop pour tout le reste.
void main() {
  test('AC-5 - isMobilePlatform is true only for iOS and Android', () {
    expect(isMobilePlatform(TargetPlatform.iOS), isTrue);
    expect(isMobilePlatform(TargetPlatform.android), isTrue);
    expect(isMobilePlatform(TargetPlatform.macOS), isFalse);
    expect(isMobilePlatform(TargetPlatform.windows), isFalse);
    expect(isMobilePlatform(TargetPlatform.linux), isFalse);
    expect(isMobilePlatform(TargetPlatform.fuchsia), isFalse);
  });

  group('EN-005 AC-2 — appRootFor', () {
    test('AC-2 - The web root wins over the visitor\'s platform', () {
      for (final platform in TargetPlatform.values) {
        expect(
          appRootFor(isWeb: true, platform: platform),
          AppRoot.web,
          reason: platform.name,
        );
      }
    });

    test('AC-2 - Native platforms keep their root', () {
      expect(
        appRootFor(isWeb: false, platform: TargetPlatform.macOS),
        AppRoot.desktop,
      );
      expect(
        appRootFor(isWeb: false, platform: TargetPlatform.windows),
        AppRoot.desktop,
      );
      expect(
        appRootFor(isWeb: false, platform: TargetPlatform.linux),
        AppRoot.desktop,
      );
      expect(
        appRootFor(isWeb: false, platform: TargetPlatform.iOS),
        AppRoot.mobile,
      );
      expect(
        appRootFor(isWeb: false, platform: TargetPlatform.android),
        AppRoot.mobile,
      );
    });
  });
}
