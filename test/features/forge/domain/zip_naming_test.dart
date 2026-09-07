import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/zip_naming.dart';

void main() {
  group('zipFileName', () {
    test('AC-8 - Back face of the second copy carries [n] then the suffix', () {
      expect(
        zipFileName(
          name: 'Kambal, Profiteering Mayor',
          copyIndex: 2,
          qty: 4,
          back: true,
          backSuffix: ' (back)',
        ),
        'Kambal, Profiteering Mayor [2] (back).png',
      );
    });

    test('AC-8 - Single copy has no index', () {
      expect(
        zipFileName(
          name: 'Sol Ring',
          copyIndex: 1,
          qty: 1,
          back: false,
          backSuffix: ' (back)',
        ),
        'Sol Ring.png',
      );
    });

    test('AC-8 - Name is slugged and a custom suffix is honoured', () {
      expect(
        zipFileName(
          name: 'Fire // Ice',
          copyIndex: 1,
          qty: 2,
          back: true,
          backSuffix: '_back',
        ),
        'Fire Ice [1]_back.png',
      );
    });
  });
}
