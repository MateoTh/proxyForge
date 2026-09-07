import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/temp_workspace.dart';

void main() {
  test('AC-6 - Create, copy, exists, dispose', () async {
    final src = File(
      p.join(
        Directory.systemTemp.path,
        'pf_src_${DateTime.now().microsecondsSinceEpoch}.png',
      ),
    )..writeAsBytesSync([1, 2, 3]);
    addTearDown(() => src.deleteSync());

    final ws = await const TempWorkspaceFactory().create();

    expect(Directory(ws.rawDir).existsSync(), isTrue);
    expect(Directory(ws.upscaledDir).existsSync(), isTrue);
    expect(
      p.isWithin(
        Directory.systemTemp.resolveSymbolicLinksSync(),
        Directory(ws.rawDir).resolveSymbolicLinksSync(),
      ),
      isTrue,
    );
    expect(
      p.basename(p.dirname(ws.rawDir)),
      startsWith('pf_'),
      reason: 'short names (Windows 256)',
    );

    await ws.copyIn(src.path, '2ed-162.png');
    expect(File(p.join(ws.rawDir, '2ed-162.png')).readAsBytesSync(), [1, 2, 3]);
    expect(
      ws.upscaledPath('2ed-162.png'),
      p.join(ws.upscaledDir, '2ed-162.png'),
    );
    expect(await ws.exists(p.join(ws.rawDir, '2ed-162.png')), isTrue);
    expect(await ws.exists(ws.upscaledPath('2ed-162.png')), isFalse);

    await ws.dispose();
    expect(Directory(p.dirname(ws.rawDir)).existsSync(), isFalse);
  });
}
