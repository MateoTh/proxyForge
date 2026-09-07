import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/archive_zip_writer.dart';
import 'package:proxyforge/features/forge/domain/models/zip_entry.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_zip_'));
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, List<int>> readZip(String path) {
    final archive = ZipDecoder().decodeBytes(File(path).readAsBytesSync());
    return {
      for (final f in archive.files)
        if (f.isFile) f.name: f.readBytes()!.toList(),
    };
  }

  test('AC-6 - Round trip, overwrite, directory creation', () async {
    final src1 = File(p.join(dir.path, 'src1.png'))
      ..writeAsBytesSync(List.generate(100, (i) => i));
    final src2 = File(p.join(dir.path, 'src2.png'))
      ..writeAsBytesSync(List.generate(50, (i) => 255 - i));
    final out = p.join(dir.path, 'out', 'deck.zip');
    const writer = ArchiveZipWriter();

    final result = await writer.write(
      zipPath: out,
      entries: [
        ZipEntry(arcname: 'a.png', sourcePath: src1.path),
        ZipEntry(arcname: 'b [1] (back).png', sourcePath: src2.path),
      ],
    );

    expect(result.path, out);
    expect(result.fileCount, 2);
    expect(result.bytes, File(out).lengthSync());
    expect(readZip(out), {
      'a.png': List.generate(100, (i) => i),
      'b [1] (back).png': List.generate(50, (i) => 255 - i),
    });

    final again = await writer.write(
      zipPath: out,
      entries: [ZipEntry(arcname: 'only.png', sourcePath: src1.path)],
    );

    expect(again.fileCount, 1);
    expect(readZip(out).keys, ['only.png']);
  });

  test('AC-6 - An empty plan still yields a valid, empty archive', () async {
    final out = p.join(dir.path, 'empty.zip');

    final result = await const ArchiveZipWriter().write(
      zipPath: out,
      entries: const [],
    );

    expect(result.fileCount, 0);
    expect(readZip(out), isEmpty);
  });
}
