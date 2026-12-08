import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/app/web_composition_root.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/settings_codec.dart';

import '../support/web_fakes.dart';

Uint8List settingsJson(ForgeSettings s) =>
    Uint8List.fromList(utf8.encode(jsonEncode(SettingsCodec.encode(s))));

/// EN-005 AC-6 : racine web montée avec des liaisons navigateur factices.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final offline = MockClient((_) async => http.Response('offline', 503));

  test(
    'AC-6 - Saved settings cannot turn upscale on or move the output',
    () async {
      final blobs = MemoryBlobs({
        '/support/settings.json': settingsJson(
          const ForgeSettings(
            outputDir: '/Users/x',
            print: PrintSettings(paper: PaperSize.letter),
          ),
        ),
      });

      final root = await buildWebForgeCubit(
        browser: fakeBindings(blobs: blobs),
        client: offline,
      );
      addTearDown(root.cubit.close);
      await root.cubit.start();

      final s = root.cubit.state.settings;
      expect(s.skipUpscale, isTrue);
      expect(s.outputDir, '/out');
      expect(s.print.paper, PaperSize.letter);
      expect(root.cubit.state.engine, isA<EngineUnavailable>());
    },
  );

  test('AC-6 - Old picked images are purged at start', () async {
    final blobs = MemoryBlobs({
      '/support/picked/1-old.jpg': Uint8List.fromList([1]),
      '/support/picked/2-dos.jpg': Uint8List.fromList([2]),
      '/support/settings.json': settingsJson(
        const ForgeSettings(
          outputDir: '/out',
          print: PrintSettings(backImagePath: '/support/picked/2-dos.jpg'),
        ),
      ),
    });

    final root = await buildWebForgeCubit(
      browser: fakeBindings(blobs: blobs),
      client: offline,
    );
    addTearDown(root.cubit.close);

    expect(root.files.list('/support/picked'), ['/support/picked/2-dos.jpg']);
    expect(blobs.entries.containsKey('/support/picked/1-old.jpg'), isFalse);
  });

  test('AC-6 - A first visit starts on the web defaults', () async {
    final root = await buildWebForgeCubit(
      browser: fakeBindings(),
      client: offline,
    );
    addTearDown(root.cubit.close);
    await root.cubit.start();

    expect(root.cubit.state.settings.outputDir, '/out');
    expect(root.cubit.state.settings.skipUpscale, isTrue);
  });
}
