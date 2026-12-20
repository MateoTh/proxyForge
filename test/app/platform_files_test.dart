import 'dart:convert';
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

  group('EN-005 AC-1 — plateforme web', () {
    test('AC-1 - web/index.html carries the title and description', () {
      final html = File('web/index.html');
      expect(html.existsSync(), isTrue, reason: 'web/ must be generated');
      final text = html.readAsStringSync();
      expect(text, contains('<title>proxyforge</title>'));
      expect(
        text,
        matches(
          RegExp(
            // FT-130 Q2 : en anglais (aperçu d'un lien collé, lu avant
            // que l'app démarre).
            r'<meta name="description"\s+content="Printable proxies from a '
            r'decklist — Magic, Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound">',
          ),
        ),
      );
    });

    test('AC-1 - web/manifest.json names the app proxyforge', () {
      final manifest = File('web/manifest.json');
      expect(manifest.existsSync(), isTrue);
      final json =
          jsonDecode(manifest.readAsStringSync()) as Map<String, Object?>;
      expect(json['name'], 'proxyforge');
      expect(json['short_name'], 'proxyforge');
    });
  });
}
