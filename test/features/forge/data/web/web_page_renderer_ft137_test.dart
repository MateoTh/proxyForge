import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_page_renderer.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

import '../../../../support/web_fakes.dart';

/// FT-137 AC-6 : vignette web — même découpe du fond perdu que le PDF et
/// la vignette desktop.
void main() {
  Uint8List png(int r, int g, int b) {
    final im = img.Image(width: 63, height: 88);
    img.fill(im, color: img.ColorRgb8(r, g, b));
    return Uint8List.fromList(img.encodePng(im));
  }

  final grid = PrintPlanner.customGrid(
    CustomLayout.copyOf(
      CutLayout.silhouette,
      paper: PaperSize.a4,
      bleed: Bleed.mm3,
      id: 's',
      name: 'S',
    ),
    Bleed.mm3,
  );

  PrintSlot slot(int column, String path) => PrintSlot(
    column: column,
    row: 0,
    tile: grid.tile(column, 0),
    card: grid.card(column, 0),
    imagePath: path,
    clip: grid.clip(column, 0),
  );

  testWidgets('AC-6 - le fond perdu coupé ne déborde pas sur la voisine', (
    tester,
  ) async {
    final files = await VirtualFiles.open(MemoryBlobs());
    await files.write('/cache/red.png', png(255, 0, 0));
    await files.write('/cache/blue.png', png(0, 0, 255));
    final plan = PrintPlan(
      grid: grid,
      pages: [
        PrintPage(
          side: PageSide.front,
          slots: [slot(0, '/cache/red.png'), slot(1, '/cache/blue.png')],
          cutMarks: const [],
        ),
      ],
      cardCount: 2,
    );
    const width = 2970;
    final bytes = await tester.runAsync(
      () => WebPageRenderer(files).render(plan, 0, widthPx: width),
    );
    final out = img.decodePng(bytes!)!;
    final scale = width / grid.pageWidth;
    (int, int, int) at(double xMm, double yMm) {
      final p = out.getPixel((xMm * scale).floor(), (yMm * scale).floor());
      return (p.r.toInt(), p.g.toInt(), p.b.toInt());
    }

    bool close((int, int, int) a, (int, int, int) b) =>
        (a.$1 - b.$1).abs() <= 8 &&
        (a.$2 - b.$2).abs() <= 8 &&
        (a.$3 - b.$3).abs() <= 8;

    final red = grid.card(0, 0);
    final blue = grid.card(1, 0);
    final y = red.y + red.height / 2;
    expect(close(at(red.right - 0.3, y), (255, 0, 0)), isTrue);
    expect(close(at(red.right + 0.3, y), (255, 0, 0)), isTrue);
    expect(close(at(blue.x - 0.3, y), (0, 0, 255)), isTrue);
    expect(close(at(blue.x + 0.3, y), (0, 0, 255)), isTrue);
  });
}
