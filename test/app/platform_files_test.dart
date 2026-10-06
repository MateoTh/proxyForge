import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-001 AC-1 : les projets natifs iOS / Android existent et portent les
/// réglages que le pipeline mobile exige (Documents visibles dans Fichiers,
/// accès réseau à Scryfall).
void main() {
  group('EN-001 AC-1 — plateformes mobiles', () {
    test('AC-1 - iOS Info.plist exposes Documents to the Files app', () {
      final plist = File('ios/Runner/Info.plist');
      expect(plist.existsSync(), isTrue, reason: 'ios/ must be generated');
      final xml = plist.readAsStringSync();
      expect(
        xml,
        matches(RegExp(r'<key>UIFileSharingEnabled</key>\s*<true\s*/>')),
      );
      expect(
        xml,
        matches(
          RegExp(r'<key>LSSupportsOpeningDocumentsInPlace</key>\s*<true\s*/>'),
        ),
      );
    });

    test('AC-1 - iOS bundle identifier and display name', () {
      final pbx = File('ios/Runner.xcodeproj/project.pbxproj');
      expect(pbx.existsSync(), isTrue);
      expect(
        pbx.readAsStringSync(),
        contains('PRODUCT_BUNDLE_IDENTIFIER = dev.thiebaultmateo.proxyforge;'),
      );
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        plist,
        matches(
          RegExp(
            r'<key>CFBundleDisplayName</key>\s*<string>proxyforge</string>',
          ),
        ),
      );
    });

    test('AC-1 - Android main manifest requests INTERNET', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml');
      expect(
        manifest.existsSync(),
        isTrue,
        reason: 'android/ must be generated',
      );
      expect(
        manifest.readAsStringSync(),
        contains('android.permission.INTERNET'),
      );
    });

    test('AC-1 - Android application id and label', () {
      final gradle = File('android/app/build.gradle.kts');
      expect(gradle.existsSync(), isTrue);
      expect(
        gradle.readAsStringSync(),
        contains('applicationId = "dev.thiebaultmateo.proxyforge"'),
      );
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:label="proxyforge"'));
    });
  });

  group('EN-002 AC-8 — Bluetooth (impression de jetons)', () {
    test('AC-8 - flutter_reactive_ble is a dependency', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        matches(RegExp(r'^  flutter_reactive_ble: ', multiLine: true)),
      );
    });

    test('AC-8 - iOS explains Bluetooth use', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        plist,
        matches(
          RegExp(
            r'<key>NSBluetoothAlwaysUsageDescription</key>\s*<string>[^<]+</string>',
          ),
        ),
      );
    });

    test('AC-8 - Android requests BLE permissions', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(
        manifest,
        matches(
          RegExp(
            r'android\.permission\.BLUETOOTH_SCAN"\s+android:usesPermissionFlags="neverForLocation"',
          ),
        ),
      );
      expect(manifest, contains('android.permission.BLUETOOTH_CONNECT'));
      for (final legacy in [
        'BLUETOOTH',
        'BLUETOOTH_ADMIN',
        'ACCESS_FINE_LOCATION',
      ]) {
        expect(
          manifest,
          matches(
            RegExp(
              'android\\.permission\\.$legacy"\\s+android:maxSdkVersion="30"',
            ),
          ),
          reason: legacy,
        );
      }
    });
  });
}
