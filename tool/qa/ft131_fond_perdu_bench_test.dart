// FT-131 (cadrage) : banc d'essai du fond perdu, hors suite. Lancé à la main :
//   FT131_DIR=<dossier> flutter test tool/qa/ft131_fond_perdu_bench_test.dart
// <dossier>/raw : les huit PNG Scryfall d'essai ; <dossier>/x2s : les mêmes à
// la taille de l'upscale ×2. Écrit dans <dossier>/out les planches A4 à 3 mm
// (avant = code actuel ; après = trois prototypes de prolongement de l'image)
// et les temps du PDF (avant / prototypes), sur une planche pleine.
// Les prototypes sont écrits ici à partir de la description de Proxxied
// (dépôt sans licence déclarée : rien n'en est repris).
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_page_renderer.dart';
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';

import 'ft131_prototype.dart';

/// Trait cyan fin au bord de coupe de chaque carte (lecture seulement).
Uint8List withCutLines(Uint8List png, PrintPlan plan, int widthPx) {
  final im = img.decodePng(png)!;
  final k = widthPx / plan.grid.pageWidth;
  final cyan = img.ColorRgb8(0, 200, 255);
  for (final s in plan.pages.first.slots) {
    final c = plan.grid.card(s.column, s.row);
    img.drawRect(
      im,
      x1: (c.x * k).round(),
      y1: (c.y * k).round(),
      x2: (c.right * k).round(),
      y2: (c.bottom * k).round(),
      color: cyan,
    );
  }
  return img.encodePng(im);
}

Future<Duration> time(Future<void> Function() run) async {
  final runs = <Duration>[];
  for (var i = 0; i < 3; i++) {
    final w = Stopwatch()..start();
    await run();
    runs.add(w.elapsed);
  }
  runs.sort();
  return runs[1];
}

void main() {
  final dir = Platform.environment['FT131_DIR'];

  test('FT-131 planches et temps', () async {
    if (dir == null) fail('FT131_DIR manquant');
    final out = Directory('$dir/out')..createSync(recursive: true);
    final log = StringBuffer();
    void say(Object o) {
      log.writeln(o);
      // ignore: avoid_print
      print(o);
    }

    // 1. Planches A4 3 mm à 300 dpi : avant, puis trois prototypes.
    const widthPx = 2480;
    final raw = [for (final (f, _, c) in cards) ('$dir/raw/$f.png', c)];
    final before = sheet(raw, extended: false);
    final beforePng = renderPageBytes(
      before,
      0,
      widthPx: widthPx,
      read: (p) => File(p).readAsBytesSync(),
    );
    File('${out.path}/avant.png').writeAsBytesSync(beforePng);
    File('${out.path}/avant-coupe.png')
        .writeAsBytesSync(withCutLines(beforePng, before, widthPx));
    for (final mode in Mode.values) {
      final ext = <(String, BorderColor)>[];
      for (final (f, label, c) in cards) {
        final flat = prototypeFlatten(
          File('$dir/raw/$f.png').readAsBytesSync(),
          3,
          mode,
        );
        final p = '${out.path}/ext-${mode.name}-$f.jpg';
        File(p).writeAsBytesSync(flat.bytes);
        ext.add((p, c));
        if (mode == Mode.auto) {
          final im = fillCorners(
            decodeRgba(File('$dir/raw/$f.png').readAsBytesSync()),
          );
          say('bascule — $label : ${darkEdge(im) ? 'étirement' : 'miroir'}');
        }
      }
      final plan = sheet(ext, extended: true);
      final png = renderPageBytes(
        plan,
        0,
        widthPx: widthPx,
        read: (p) => File(p).readAsBytesSync(),
      );
      File('${out.path}/apres-${mode.name}.png').writeAsBytesSync(png);
      File('${out.path}/apres-${mode.name}-coupe.png')
          .writeAsBytesSync(withCutLines(png, before, widthPx));
    }

    // 1 bis. Gros plans à 300 dpi : la jonction des quatre premières cartes,
    // et une carte classique à bordure noire (Lightning Bolt M10) prolongée
    // en miroir puis en étirement.
    final g = before.grid;
    final k = widthPx / g.pageWidth;
    final c11 = g.card(1, 1);
    for (final name in [
      'avant-coupe',
      for (final m in Mode.values) 'apres-${m.name}-coupe',
    ]) {
      final page = img.decodePng(
        File('${out.path}/$name.png').readAsBytesSync(),
      )!;
      final cx = (c11.x * k).round(), cy = (c11.y * k).round();
      File('${out.path}/zoom-$name.png').writeAsBytesSync(
        img.encodePng(
          img.copyCrop(page, x: cx - 180, y: cy - 180, width: 360, height: 360),
        ),
      );
    }
    final bolt = File('$dir/demo/m10-146.png');
    if (bolt.existsSync()) {
      final im = fillCorners(decodeRgba(bolt.readAsBytesSync()));
      say(
        'bascule — Lightning Bolt (M10) 146 — black : '
        '${darkEdge(im) ? 'étirement' : 'miroir'}',
      );
      final b = bleedPx(im.width, 3);
      final tiles = [
        for (final m in [Mode.mirror, Mode.stretch]) extend(im, b, m),
      ];
      final both = img.Image(
        width: tiles[0].width * 2 + 20,
        height: tiles[0].height,
        numChannels: 3,
      );
      img.fill(both, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(both, tiles[0]);
      img.compositeImage(both, tiles[1], dstX: tiles[0].width + 20);
      for (final dx in [0, tiles[0].width + 20]) {
        img.drawRect(
          both,
          x1: dx + b,
          y1: b,
          x2: dx + b + im.width,
          y2: b + im.height,
          color: img.ColorRgb8(0, 200, 255),
        );
      }
      File('${out.path}/bolt-miroir-etirement.png')
          .writeAsBytesSync(img.encodePng(both));
    }

    // 2. Temps du PDF, planche pleine (9 emplacements, 8 images distinctes),
    // images à la taille de l'upscale ×2, comme sur desktop.
    final x2 = [for (final (f, _, c) in cards) ('$dir/x2s/$f.png', c)];
    final plan = sheet(x2, extended: false);
    for (final concurrency in [4, 1]) {
      final avant = await time(
        () =>
            NativePdfWriter(concurrency: concurrency)
                .write(pdfPath: '${out.path}/bench-avant.pdf', plan: plan),
      );
      say('PDF ×2, $concurrency en vol — avant : ${avant.inMilliseconds} ms');
      for (final mode in [Mode.mirror, Mode.auto]) {
        Future<FlatJpeg> flatten(
          String path,
          int rgb, {
          int quality = 92,
          ColorCorrection color = ColorCorrection.neutral,
        }) async {
          final bytes = await File(path).readAsBytes();
          return Isolate.run(() => prototypeFlatten(bytes, 3, mode));
        }

        final apres = await time(
          () => NativePdfWriter(
            concurrency: concurrency,
            flatten: flatten,
          ).write(pdfPath: '${out.path}/bench-${mode.name}.pdf', plan: plan),
        );
        say(
          'PDF ×2, $concurrency en vol — prototype ${mode.name} : '
          '${apres.inMilliseconds} ms',
        );
      }
    }
    File('${out.path}/temps.txt').writeAsStringSync(log.toString());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
