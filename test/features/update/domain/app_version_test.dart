import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';

/// FT-115 AC-1 : analyse et comparaison des versions.
void main() {
  AppVersion v(String text) => AppVersion.tryParse(text)!;

  group('AC-1 tryParse', () {
    test('accepts 1.2.3, v1.2.3 and a build suffix', () {
      expect(AppVersion.tryParse('1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('v1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('1.2.3+4'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('v0.1.10'), const AppVersion(0, 1, 10));
    });

    test('rejects malformed tags', () {
      for (final bad in [
        '',
        '—',
        'latest',
        'nightly',
        'v1.2',
        '1.2.3.4',
        '1.2.3-beta',
        'V1.2.3',
        ' 1.2.3',
        'v1.x.3',
        '1..3',
      ]) {
        expect(AppVersion.tryParse(bad), isNull, reason: bad);
      }
    });

    test('prints without v', () {
      expect(v('v0.1.3').toString(), '0.1.3');
    });
  });

  group('AC-1 compare', () {
    test('0.1.10 is newer than 0.1.9 (numbers, not text)', () {
      expect(v('0.1.10') > v('0.1.9'), isTrue);
      expect(v('0.1.9') > v('0.1.10'), isFalse);
    });

    test('major, then minor, then patch', () {
      expect(v('1.0.0') > v('0.99.99'), isTrue);
      expect(v('0.2.0') > v('0.1.99'), isTrue);
      expect(v('0.1.3') > v('0.1.2'), isTrue);
    });

    test('equal versions compare to zero', () {
      expect(v('v0.1.2').compareTo(v('0.1.2+3')), 0);
      expect(v('0.1.2') > v('0.1.2'), isFalse);
    });
  });
}
