import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/process_file_revealer.dart';

void main() {
  group('ProcessFileRevealer', () {
    test('AC-4 - macOS reveals with open -R', () async {
      final calls = <List<String>>[];
      final revealer = ProcessFileRevealer(
        platform: TargetPlatform.macOS,
        run: (executable, args) async => calls.add([executable, ...args]),
      );

      await revealer.reveal('/out/deck-test.zip');

      expect(calls, [
        ['open', '-R', '/out/deck-test.zip'],
      ]);
    });

    test('AC-4 - Windows reveals with explorer /select', () async {
      final calls = <List<String>>[];
      final revealer = ProcessFileRevealer(
        platform: TargetPlatform.windows,
        run: (executable, args) async => calls.add([executable, ...args]),
      );

      await revealer.reveal(r'C:\out\deck-test.zip');

      expect(calls, [
        ['explorer', r'/select,C:\out\deck-test.zip'],
      ]);
    });

    test('AC-5 (FT-012) - open launches the default application', () async {
      final calls = <List<String>>[];
      final mac = ProcessFileRevealer(
        platform: TargetPlatform.macOS,
        run: (executable, args) async => calls.add([executable, ...args]),
      );
      final win = ProcessFileRevealer(
        platform: TargetPlatform.windows,
        run: (executable, args) async => calls.add([executable, ...args]),
      );

      await mac.open('/out/deck-test.pdf');
      await win.open(r'C:\out\deck-test.pdf');

      expect(calls, [
        ['open', '/out/deck-test.pdf'],
        ['explorer', r'C:\out\deck-test.pdf'],
      ]);
    });
  });
}
