import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';

void main() {
  group('formats', () {
    test('AC-8 - Bytes', () {
      expect(formatBytes(412000000), '412\u00a0Mo');
      expect(formatBytes(1300000000), '1,3\u00a0Go');
      expect(formatBytes(0), '0\u00a0Mo');
      expect(formatBytes(999999999), '1000\u00a0Mo');
    });

    test('AC-8 - Not-found chip', () {
      expect(
        notFoundChip(
          const NotFoundCard(
            name: 'Slaughter Specialist',
            setCode: 'pmid',
            number: '122p',
          ),
        ),
        '(PMID) 122p',
      );
      expect(
        notFoundChip(const NotFoundCard(name: 'Fire // Ice')),
        'Fire // Ice',
      );
    });
  });

  test('AC-8 (FT-006) - Output write failure copy', () {
    const f = OutputWriteFailed(path: '/out/deck.zip', reason: 'Disk full');
    expect(failureTitle(f), 'Écriture impossible');
    expect(
      failureBody(f),
      'Le ZIP n’a pas pu être écrit dans /out/deck.zip : Disk full.',
    );
    expect(f.retryable, isTrue);
  });
}
