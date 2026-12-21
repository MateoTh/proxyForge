// FT-131 AC-9 et AC-11 : banc du fond perdu sur le vrai code, hors suite.
//   FT131_DIR=<dossier> flutter test tool/qa/ft131_fond_perdu_bench_test.dart
// <dossier>/raw : les huit PNG Scryfall d'essai ; <dossier>/x2s : les mêmes à
// la taille de l'upscale ×2 ; <dossier>/x2j : les mêmes en JPEG. Écrit dans
// <dossier>/apres : la planche A4 à 3 mm en PDF (images brutes) et sa
// vignette à 300 dpi, puis les temps du PDF sur une planche pleine.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/image_page_renderer.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';

import 'ft131_cards.dart';

Future<int> medianMs(Future<void> Function() run) async {
  final runs = <int>[];
  for (var i = 0; i < 3; i++) {
    final w = Stopwatch()..start();
    await run();
    runs.add(w.elapsedMilliseconds);
  }
  runs.sort();
  return runs[1];
}

void main() {
  final dir = Platform.environment['FT131_DIR'];

  test('FT-131 planche et temps (après)', () async {
    if (dir == null) fail('FT131_DIR manquant');
    final out = Directory('$dir/apres')..createSync(recursive: true);
    final log = StringBuffer();
    void say(Object o) {
      log.writeln(o);
      // ignore: avoid_print
      print(o);
    }

    final raw = sheet([for (final (f, _) in cards) '$dir/raw/$f.png']);
    await const NativePdfWriter().write(
      pdfPath: '${out.path}/planche-3mm.pdf',
      plan: raw,
    );
    File('${out.path}/vignette-300dpi.png').writeAsBytesSync(
      renderPageBytes(
        raw,
        0,
        widthPx: 3508,
        read: (p) => File(p).readAsBytesSync(),
      ),
    );

    for (final (folder, ext) in [('x2s', 'png'), ('x2j', 'jpg')]) {
      final plan = sheet([for (final (f, _) in cards) '$dir/$folder/$f.$ext']);
      for (final concurrency in [4, 1]) {
        final ms = await medianMs(
          () =>
              NativePdfWriter(concurrency: concurrency)
                  .write(pdfPath: '${out.path}/bench.pdf', plan: plan),
        );
        say('PDF $folder, $concurrency en vol — après : $ms ms');
      }
    }
    File('${out.path}/temps.txt').writeAsStringSync(log.toString());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
