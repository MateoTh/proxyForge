import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/io_file_probe.dart';

void main() {
  test('AC-7 - exists and listFiles on a temp dir', () async {
    final dir = Directory.systemTemp.createTempSync('proxyforge_probe_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, 'a.param')).writeAsStringSync('');
    File(p.join(dir.path, 'a.bin')).writeAsStringSync('');
    Directory(p.join(dir.path, 'sub')).createSync();

    const probe = IoFileProbe();

    expect(await probe.exists(dir.path), isTrue, reason: 'directory');
    expect(
      await probe.exists(p.join(dir.path, 'a.param')),
      isTrue,
      reason: 'file',
    );
    expect(await probe.exists(p.join(dir.path, 'nope')), isFalse);
    expect(await probe.listFiles(dir.path), ['a.bin', 'a.param']);
    expect(await probe.listFiles(p.join(dir.path, 'nope')), isEmpty);
  });
}
