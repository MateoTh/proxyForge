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
}
