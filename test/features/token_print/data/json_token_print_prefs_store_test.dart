import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/token_print/data/json_token_print_prefs_store.dart';
import 'package:proxyforge/features/token_print/domain/models/thermal_settings.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';

/// FT-070 AC-1 : préférences d'impression persistées en JSON local.
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('prefs');
    file = File(p.join(dir.path, 'token_print.json'));
  });

  tearDown(() => dir.deleteSync(recursive: true));

  group('FT-070 AC-1 — préférences', () {
    test('AC-1 - round trip', () async {
      final store = JsonTokenPrintPrefsStore(file);
      const prefs = TokenPrintPrefs(
        printer: SavedPrinter(id: 'AA:BB:CC:DD:EE:FF', name: 'GB03'),
        density: ThermalDensity.dark,
      );

      await store.save(prefs);

      expect(await JsonTokenPrintPrefsStore(file).load(), prefs);
      expect(File('${file.path}.part').existsSync(), isFalse);
    });

    test('AC-1 - forgetting the printer is saved too', () async {
      final store = JsonTokenPrintPrefsStore(file);
      await store.save(
        const TokenPrintPrefs(
          printer: SavedPrinter(id: 'x', name: 'GB03'),
        ),
      );

      await store.save(const TokenPrintPrefs());

      expect(await store.load(), const TokenPrintPrefs());
    });

    final broken = {
      'missing file': null,
      'invalid JSON': '{not json',
      'not an object': '[1, 2]',
      'unknown density': '{"density": "ultra"}',
      'printer without id': '{"printer": {"name": "GB03"}}',
    };
    broken.forEach((label, content) {
      test('AC-1 - $label → defaults', () async {
        if (content != null) file.writeAsStringSync(content);

        final prefs = await JsonTokenPrintPrefsStore(file).load();

        expect(prefs, const TokenPrintPrefs());
        expect(prefs.printer, isNull);
        expect(prefs.density, ThermalDensity.normal);
      });
    });
  });
}
