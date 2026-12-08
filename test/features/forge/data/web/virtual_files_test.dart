import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';

import '../../../../support/web_fakes.dart';

Uint8List bytes(List<int> b) => Uint8List.fromList(b);

/// EN-005 AC-3 : fichiers virtuels — `/support/` persisté, `/cache/` et
/// `/out/` pour la visite.
void main() {
  group('EN-005 AC-3 — VirtualFiles', () {
    test('AC-3 - Support files survive a new visit', () async {
      final blobs = MemoryBlobs();
      final first = await VirtualFiles.open(blobs);
      await first.write('/support/settings.json', bytes([1, 2]));
      await first.write('/cache/scryfall/a.png', bytes([3]));
      await first.write('/out/deck.pdf', bytes([4]));

      final again = await VirtualFiles.open(blobs);

      expect(again.read('/support/settings.json'), [1, 2]);
      expect(again.exists('/cache/scryfall/a.png'), isFalse);
      expect(again.exists('/out/deck.pdf'), isFalse);
      expect(blobs.entries.keys, ['/support/settings.json']);
    });

    test('AC-3 - A path outside the three zones is refused', () async {
      final files = await VirtualFiles.open(MemoryBlobs());
      expect(() => files.write('/tmp/x', bytes([1])), throwsArgumentError);
      expect(() => files.read('/tmp/x'), throwsArgumentError);
      expect(() => files.write('relative/x', bytes([1])), throwsArgumentError);
    });

    test(
      'AC-3 - A failed persistent write keeps the file for the visit',
      () async {
        final blobs = MemoryBlobs()..failWrites = true;
        final files = await VirtualFiles.open(blobs);

        await expectLater(
          files.write('/support/designs/index.json', bytes([7])),
          throwsA(anything),
        );
        expect(files.read('/support/designs/index.json'), [7]);
      },
    );

    test('AC-3 - Paths are normalized POSIX paths', () async {
      final files = await VirtualFiles.open(MemoryBlobs());
      await files.write('/out//x/../deck.pdf', bytes([1]));
      expect(files.exists('/out/deck.pdf'), isTrue);
      expect(files.length('/out/deck.pdf'), 1);
    });

    test(
      'AC-3 - read returns the stored instance (MemoryImage identity)',
      () async {
        final files = await VirtualFiles.open(MemoryBlobs());
        await files.write('/support/designs/a.png', bytes([1, 2, 3]));
        expect(
          identical(
            files.read('/support/designs/a.png'),
            files.read('/support/designs/a.png'),
          ),
          isTrue,
        );
      },
    );

    test('AC-3 - A missing file raises VirtualFileNotFound', () async {
      final files = await VirtualFiles.open(MemoryBlobs());
      expect(
        () => files.read('/cache/none.png'),
        throwsA(
          isA<VirtualFileNotFound>().having(
            (e) => e.path,
            'path',
            '/cache/none.png',
          ),
        ),
      );
    });

    test('AC-3 - list, delete and deleteUnder', () async {
      final blobs = MemoryBlobs();
      final files = await VirtualFiles.open(blobs);
      await files.write('/support/picked/b.jpg', bytes([1]));
      await files.write('/support/picked/a.jpg', bytes([2]));
      await files.write('/support/pickedx/c.jpg', bytes([3]));
      await files.write('/support/settings.json', bytes([4]));

      expect(files.list('/support/picked'), [
        '/support/picked/a.jpg',
        '/support/picked/b.jpg',
      ]);

      await files.delete('/support/picked/a.jpg');
      expect(files.exists('/support/picked/a.jpg'), isFalse);
      expect(blobs.entries.containsKey('/support/picked/a.jpg'), isFalse);

      await files.deleteUnder('/support/picked');
      expect(files.list('/support/picked'), isEmpty);
      expect(files.exists('/support/pickedx/c.jpg'), isTrue);
      expect(blobs.entries.keys.toSet(), {
        '/support/pickedx/c.jpg',
        '/support/settings.json',
      });
    });

    test('AC-3 - Visit-only writes never reach the persistent store', () async {
      final blobs = MemoryBlobs();
      final files = await VirtualFiles.open(blobs);
      await files.write('/cache/a.png', bytes([1]));
      await files.write('/out/b.pdf', bytes([1]));
      await files.delete('/out/b.pdf');
      expect(blobs.puts, 0);
    });
  });
}
