import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/io_text_writer.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_txt_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('AC-3 - Writes UTF-8, creates the directory, overwrites', () async {
    const writer = IoTextWriter();
    final path = p.join(dir.path, 'out', 'deck.decklist.txt');

    await writer.write(path, '2 Adrix and Nev, Twincasters (C21) 336\n');
    expect(
      File(path).readAsStringSync(),
      '2 Adrix and Nev, Twincasters (C21) 336\n',
    );

    await writer.write(path, '1 Sol Ring (C21) 263\n');
    expect(File(path).readAsStringSync(), '1 Sol Ring (C21) 263\n');
  });
}
