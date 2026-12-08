@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/web/browser_bindings.dart';

/// EN-005 AC-6 : vraie base IndexedDB, dans Chrome
/// (`flutter test --platform chrome test/web/`).
void main() {
  test('AC-6 - IndexedDB round trip: put, loadAll, remove', () async {
    final blobs = createBrowserBindings().blobs;
    await blobs.remove('/support/test.bin');
    await blobs.put('/support/test.bin', Uint8List.fromList([1, 2, 3]));

    final again = createBrowserBindings().blobs;
    expect((await again.loadAll())['/support/test.bin'], [1, 2, 3]);

    await again.remove('/support/test.bin');
    expect(
      (await createBrowserBindings().blobs.loadAll()).containsKey(
        '/support/test.bin',
      ),
      isFalse,
    );
  });
}
