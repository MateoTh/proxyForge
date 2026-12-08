import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/web/best_effort_blobs.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';

import '../../../../support/web_fakes.dart';

/// QA EN-005 (constats 1 et 2) : la persistance du web est au mieux. Une
/// IndexedDB refusée ou une écriture en échec ne bloquent ni le démarrage ni
/// l'appelant ; les fichiers restent pour la visite.
void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);

  test('QA - Loads and writes through when IndexedDB works', () async {
    final inner = MemoryBlobs({'/support/a': bytes});
    final blobs = BestEffortBlobs(inner);

    expect((await blobs.loadAll()).keys, ['/support/a']);
    await blobs.put('/support/b', bytes);
    await blobs.remove('/support/a');

    expect(inner.entries.keys, ['/support/b']);
    expect(blobs.degraded, isFalse);
  });

  test('QA - A refused IndexedDB loads nothing and stops writing', () async {
    final errors = <Object>[];
    final inner = MemoryBlobs()..failLoad = true;
    final blobs = BestEffortBlobs(inner, onError: errors.add);

    expect(await blobs.loadAll(), isEmpty);
    await blobs.put('/support/b', bytes);
    await blobs.remove('/support/b');

    expect(blobs.degraded, isTrue);
    expect(inner.puts, 0);
    expect(errors, hasLength(1));
  });

  test('QA - A failed write is reported, not thrown', () async {
    final errors = <Object>[];
    final inner = MemoryBlobs()..failWrites = true;
    final blobs = BestEffortBlobs(inner, onError: errors.add);

    await blobs.put('/support/b', bytes);

    expect(errors, hasLength(1));
    expect(blobs.degraded, isFalse);
  });

  test('QA - Over VirtualFiles, a failed write keeps the file', () async {
    final inner = MemoryBlobs()..failWrites = true;
    final files = await VirtualFiles.open(BestEffortBlobs(inner));

    await files.write('/support/picked/1/a.png', bytes);

    expect(files.read('/support/picked/1/a.png'), same(bytes));
  });
}
