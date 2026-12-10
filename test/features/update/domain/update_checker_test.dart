import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';
import 'package:proxyforge/features/update/domain/update_checker.dart';

import '../../../support/update_fakes.dart';

/// FT-115 AC-1, AC-2 : la version publiée est-elle plus récente ?
void main() {
  Future<AppVersion?> check(String local, String? remote) => UpdateChecker(
    source: FakeReleaseSource([remote]),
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
}
