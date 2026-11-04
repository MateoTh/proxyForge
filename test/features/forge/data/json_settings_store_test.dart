import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/json_settings_store.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

const initial = ForgeSettings(outputDir: '/docs/proxyforge');

/// EN-004 AC-4 / AC-5 : réglages dans `<support>/settings.json`.
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('settings');
    file = File(p.join(dir.path, 'settings.json'));
  });

  tearDown(() => dir.deleteSync(recursive: true));

  group('EN-004 AC-4 JsonSettingsStore', () {
    test('round trip, no .part left behind', () async {
      const s = ForgeSettings(
        outputDir: '/out',
        output: OutputKind.zip,
        print: PrintSettings(paper: PaperSize.letter),
      );
      await JsonSettingsStore(file).save(s);
      expect(await JsonSettingsStore(file).load(initial: initial), s);
      expect(File('${file.path}.part').existsSync(), isFalse);
    });

    test('absent or unreadable file gives null', () async {
      expect(await JsonSettingsStore(file).load(initial: initial), isNull);
      file.writeAsStringSync('{pas du json');
      expect(await JsonSettingsStore(file).load(initial: initial), isNull);
    });

    test('a custom back whose file is gone is dropped', () async {
      final back = File(p.join(dir.path, 'dos.jpg'))..writeAsStringSync('x');
      final s = ForgeSettings(
        outputDir: '/out',
        print: PrintSettings(backImagePath: back.path),
      );
      final store = JsonSettingsStore(file);
      await store.save(s);
      expect(
        (await store.load(initial: initial))!.print.backImagePath,
        back.path,
      );
      back.deleteSync();
      expect((await store.load(initial: initial))!.print.backImagePath, isNull);
    });

    test(
      'a built-in back keeps its preset (re-materialized at start)',
      () async {
        const s = ForgeSettings(
          outputDir: '/out',
          print: PrintSettings(
            backImagePath: '/gone/cache/proxy.jpg',
            backPreset: BackPreset.proxy,
          ),
        );
        await JsonSettingsStore(file).save(s);
        final loaded = (await JsonSettingsStore(file).load(initial: initial))!;
        expect(loaded.print.backPreset, BackPreset.proxy);
      },
    );
  });

  group('EN-004 AC-5 EnforcedSettingsStore', () {
    test('mobile forces no upscale and PDF only after reading', () async {
      await JsonSettingsStore(
        file,
      ).save(const ForgeSettings(outputDir: '/out', output: OutputKind.both));
      final store = EnforcedSettingsStore(
        JsonSettingsStore(file),
        enforce: (s) => s.copyWith(skipUpscale: true, output: OutputKind.pdf),
      );
      final s = (await store.load(initial: initial))!;
      expect(s.skipUpscale, isTrue);
      expect(s.output, OutputKind.pdf);
    });
  });
}
