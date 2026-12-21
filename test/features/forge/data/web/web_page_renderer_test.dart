import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_page_renderer.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_page_renderer.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/page_renderer.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

import '../../../../support/web_fakes.dart';

/// FT-086 AC-4 : vignettes des pages sur le web, dessinées avec `dart:ui`
/// depuis les fichiers virtuels — même géométrie que `renderPageBytes`
/// (fond blanc, carte, emplacement vide non dessiné, dos tête en bas).
/// FT-131 AC-10 : l'image prolongée en miroir couvre la tuile.
void main() {
  // Source : quart haut-gauche bleu, le reste rouge.
  Uint8List cornerPng() {
    final im = img.Image(width: 20, height: 28);
    img.fill(im, color: img.ColorRgb8(255, 0, 0));
    img.fillRect(
      im,
      x1: 0,
      y1: 0,
      x2: 9,
      y2: 13,
      color: img.ColorRgb8(0, 0, 255),
    );
    return Uint8List.fromList(img.encodePng(im));
  }

  final grid = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);

  PrintSlot slot(int column, {String? path, bool upsideDown = false}) =>
      PrintSlot(
        column: column,
        row: 0,
        tile: grid.tile(column, 0),
        card: grid.card(column, 0),
        imagePath: path,
        upsideDown: upsideDown,
      );

  final plan = PrintPlan(
    grid: grid,
    pages: [
      PrintPage(
        side: PageSide.front,
        slots: [
          slot(0, path: '/cache/scryfall/corner.png'),
          slot(1, path: '/cache/scryfall/corner.png', upsideDown: true),
          slot(2),
        ],
        cutMarks: const [],
      ),
    ],
    cardCount: 2,
  );

  test('AC-4 - WebPageRenderer is a PageRenderer', () async {
    final files = await VirtualFiles.open(MemoryBlobs());
    expect(WebPageRenderer(files), isA<PageRenderer>());
  });

  testWidgets('AC-4 - Same layout as renderPageBytes', (tester) async {
    const width = 300;
    final files = await VirtualFiles.open(MemoryBlobs());
    await files.write('/cache/scryfall/corner.png', cornerPng());

    final bytes = await tester.runAsync(
      () => WebPageRenderer(files).render(plan, 0, widthPx: width),
    );
    final reference = renderPageBytes(
      plan,
      0,
      widthPx: width,
      read: files.read,
    );

    final out = img.decodePng(bytes!)!;
    final ref = img.decodePng(reference)!;
    expect(out.width, width);
    expect(out.height, ref.height);

    final scale = width / grid.pageWidth;
    (int, int, int) rgb(img.Image im, double xMm, double yMm) {
      final p = im.getPixel((xMm * scale).floor(), (yMm * scale).floor());
      return (p.r.toInt(), p.g.toInt(), p.b.toInt());
    }

    // Points d'échantillonnage au cœur des zones (pas sur les bords, où le
    // filtrage peut différer d'un moteur à l'autre).
    final samples = <(String, double, double)>[
      ('marge', 1, 1),
      for (final c in [0, 1, 2]) ...[
        (
          'gouttière gauche $c, haut',
          grid.tile(c, 0).x + grid.bleed / 2,
          grid.tile(c, 0).y + grid.tile(c, 0).height / 4,
        ),
        (
          'gouttière droite $c, bas',
          grid.tile(c, 0).right - grid.bleed / 2,
          grid.tile(c, 0).bottom - grid.tile(c, 0).height / 4,
        ),
        (
          'carte $c, haut-gauche',
          grid.card(c, 0).x + grid.card(c, 0).width / 4,
          grid.card(c, 0).y + grid.card(c, 0).height / 4,
        ),
        (
          'carte $c, bas-droite',
          grid.card(c, 0).right - grid.card(c, 0).width / 4,
          grid.card(c, 0).bottom - grid.card(c, 0).height / 4,
        ),
      ],
    ];
    for (final (label, x, y) in samples) {
      final got = rgb(out, x, y);
      final want = rgb(ref, x, y);
      expect(
        (got.$1 - want.$1).abs() <= 8 &&
            (got.$2 - want.$2).abs() <= 8 &&
            (got.$3 - want.$3).abs() <= 8,
        isTrue,
        reason: '$label : $got au lieu de $want',
      );
    }
    // FT-131 : la gouttière gauche de la carte à l'endroit prolonge son
    // quart bleu ; celle de droite, en bas, de la carte tête en bas aussi.
    expect(
      rgb(
        ref,
        grid.tile(0, 0).x + grid.bleed / 2,
        grid.tile(0, 0).y + grid.tile(0, 0).height / 4,
      ),
      (0, 0, 255),
    );
    expect(
      rgb(
        ref,
        grid.tile(1, 0).right - grid.bleed / 2,
        grid.tile(1, 0).bottom - grid.tile(1, 0).height / 4,
      ),
      (0, 0, 255),
    );
    // Garde-fou : la référence a bien du bleu en haut à gauche de la carte
    // à l'endroit, et en bas à droite de la carte tête en bas.
    expect(
      rgb(
        ref,
        grid.card(0, 0).x + grid.card(0, 0).width / 4,
        grid.card(0, 0).y + grid.card(0, 0).height / 4,
      ),
      (0, 0, 255),
    );
    expect(
      rgb(
        ref,
        grid.card(1, 0).right - grid.card(1, 0).width / 4,
        grid.card(1, 0).bottom - grid.card(1, 0).height / 4,
      ),
      (0, 0, 255),
    );
  });

  testWidgets('AC-4 - A missing image fails the page', (tester) async {
    final files = await VirtualFiles.open(MemoryBlobs());

    final error = await tester.runAsync(() async {
      try {
        await WebPageRenderer(files).render(plan, 0, widthPx: 300);
        return null;
      } on Object catch (e) {
        return e;
      }
    });

    expect(error, isA<VirtualFileNotFound>());
  });
}
