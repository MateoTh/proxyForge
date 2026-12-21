// FT-131 (cadrage) : temps du PDF côté web, hors suite. Le cœur PDF tourne
// dans Chrome, une image à la fois sur le fil principal, comme
// `WebPdfWriter`. Les PNG d'essai sont servis en local avec CORS :
//   flutter test --platform chrome tool/qa/ft131_web_bench_test.dart \
//     --dart-define=FT131_URL=http://localhost:8131
@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/data/pdf/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';

import 'ft131_prototype.dart';

const String base = String.fromEnvironment('FT131_URL');

void main() {
  test('FT-131 temps du PDF web', () async {
    final files = <String, Uint8List>{};
    for (final (f, _, _) in cards) {
      final name = Uri.encodeComponent('$f.png');
      files[f] = (await http.get(Uri.parse('$base/raw/$name'))).bodyBytes;
    }
    final plan = sheet([
      for (final (f, _, c) in cards) (f, c),
    ], extended: false);

    Future<int> run(FlattenFn flatten) async {
      final runs = <int>[];
      for (var i = 0; i < 3; i++) {
        final w = Stopwatch()..start();
        var size = 0;
        await writePdfDocument(
          plan: plan,
          add: (b) => size += b.length,
          flatten: flatten,
          concurrency: 1,
        );
        runs.add(w.elapsedMilliseconds);
      }
      runs.sort();
      return runs[1];
    }

    final avant = await run((
      path,
      rgb, {
      int quality = 92,
      ColorCorrection color = ColorCorrection.neutral,
    }) async {
      await Future<void>.delayed(Duration.zero);
      return flattenBytes(files[path]!, rgb, quality: quality, color: color);
    });
    final lines = <String>['PDF web, 1 en vol — avant : $avant ms'];
    for (final mode in [Mode.mirror, Mode.auto]) {
      final t = await run((
        path,
        rgb, {
        int quality = 92,
        ColorCorrection color = ColorCorrection.neutral,
      }) async {
        await Future<void>.delayed(Duration.zero);
        return prototypeFlatten(files[path]!, 3, mode);
      });
      lines.add('PDF web, 1 en vol — prototype ${mode.name} : $t ms');
    }
    // ignore: avoid_print
    lines.forEach(print);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
