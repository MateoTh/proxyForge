import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/web/browser_file_revealer.dart';
import 'package:proxyforge/features/forge/data/web/clearing_pipeline.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_pickers.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/web_fakes.dart';

/// EN-005 AC-5 / AC-6 : sélecteurs par octets, révélation par téléchargement,
/// sorties vidées à chaque run.
void main() {
  late VirtualFiles files;
  setUp(() async => files = await VirtualFiles.open(MemoryBlobs()));

  group('EN-005 AC-5 — WebDecklistPicker', () {
    test('AC-5 - A picked .txt is decoded as UTF-8 without its BOM', () async {
      List<String>? asked;
      final picker = WebDecklistPicker(
        pick: (extensions) async {
          asked = extensions;
          return PickedBytes(
            name: 'deck.txt',
            bytes: Uint8List.fromList([
              0xEF,
              0xBB,
              0xBF,
              ...utf8.encode('1 Éclair'),
            ]),
          );
        },
      );
      final picked = await picker.pick();
      // FT-118 AC-2 : `.ydk` aussi, quel que soit le jeu.
      expect(asked, ['txt', 'ydk']);
      expect(picked!.name, 'deck.txt');
      expect(picked.text, '1 Éclair');
    });

    test('AC-5 - A cancelled pick gives null', () async {
      final picker = WebDecklistPicker(pick: (_) async => null);
      expect(await picker.pick(), isNull);
    });
  });

  group('EN-005 AC-5 — WebPathPicker', () {
    test('AC-5 - There is no output folder to pick', () async {
      final picker = WebPathPicker(
        files,
        pick: (_) async => fail('no picker for a folder'),
      );
      expect(await picker.pickDirectory(), isNull);
    });

    test('AC-5 - A picked image is written under /support/picked/', () async {
      List<String>? asked;
      final picker = WebPathPicker(
        files,
        pick: (extensions) async {
          asked = extensions;
          return PickedBytes(
            name: 'dos.jpg',
            bytes: Uint8List.fromList([1, 2]),
          );
        },
        clock: () => DateTime.fromMillisecondsSinceEpoch(1765190000000),
      );
      final path = await picker.pickImage(fromFiles: true);
      expect(asked, ['png', 'jpg', 'jpeg']);
      expect(path, '/support/picked/1765190000000/dos.jpg');
      expect(files.read(path!), [1, 2]);
    });

    test('AC-5 - A cancelled image pick gives null', () async {
      final picker = WebPathPicker(files, pick: (_) async => null);
      expect(await picker.pickImage(), isNull);
      expect(files.list('/support/picked'), isEmpty);
    });
  });

  group('EN-005 AC-5 — BrowserFileRevealer', () {
    late FakeBrowserFiles browser;
    late BrowserFileRevealer revealer;

    setUp(() async {
      browser = FakeBrowserFiles();
      revealer = BrowserFileRevealer(files: files, browser: browser);
      await files.write('/out/deck.pdf', [1, 2, 3]);
      await files.write('/out/deck.decklist.txt', [4, 5]);
    });

    test('AC-5 - Revealing a file downloads it', () async {
      await revealer.reveal('/out/deck.pdf');
      await revealer.reveal('/out/deck.decklist.txt');
      expect(
        [for (final (n, b, m) in browser.downloads) (n, b.join(','), m)],
        [
          ('deck.pdf', '1,2,3', 'application/pdf'),
          ('deck.decklist.txt', '4,5', 'text/plain'),
        ],
      );
      expect(browser.tabs, isEmpty);
    });

    test('AC-5 - Opening a PDF shows it in a new tab', () async {
      await revealer.open('/out/deck.pdf');
      expect(browser.tabs.single.$1.toList(), [1, 2, 3]);
      expect(browser.tabs.single.$2, 'application/pdf');
      expect(browser.downloads, isEmpty);
    });

    test('AC-5 - A blocked tab falls back to a download', () async {
      browser.allowTabs = false;
      await revealer.open('/out/deck.pdf');
      expect(browser.downloads.single.$1, 'deck.pdf');
    });

    test('AC-5 - A folder or a missing path does nothing', () async {
      await revealer.reveal('/out');
      await revealer.open('/out');
      await revealer.reveal('/out/absent.pdf');
      expect(browser.downloads, isEmpty);
      expect(browser.tabs, isEmpty);
    });
  });

  test('AC-6 - Each run starts with an empty output folder', () async {
    await files.write('/out/old.pdf', [1]);
    await files.write('/support/settings.json', [2]);
    final inner = FakePipeline();
    final pipeline = ClearingPipeline(inner: inner, files: files);

    final sub = pipeline
        .run(
          const ForgeRequest(
            text: '1 Bolt',
            settings: ForgeSettings(outputDir: '/out'),
            baseName: 'decklist',
          ),
        )
        .listen((_) {});
    addTearDown(sub.cancel);
    await pumpEventQueue();

    expect(files.exists('/out/old.pdf'), isFalse);
    expect(files.exists('/support/settings.json'), isTrue);
    expect(inner.runs, 1);
  });
}
