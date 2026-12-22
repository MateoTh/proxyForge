import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_page_renderer.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-137 AC-6 : vignette desktop — deux cartes séparées de 1,25 mm avec
/// 3 mm de fond perdu : chaque fond perdu s'arrête au milieu de l'écart, il
/// ne déborde pas sur la carte voisine.
void main() {
  Uint8List png(int r, int g, int b) {
    final im = img.Image(width: 63, height: 88);
    img.fill(im, color: img.ColorRgb8(r, g, b));
    return Uint8List.fromList(img.encodePng(im));
  }

  final files = {'/red.png': png(255, 0, 0), '/blue.png': png(0, 0, 255)};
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

  test('AC-6 - le fond perdu coupé ne déborde pas sur la voisine', () {
    final plan = PrintPlan(
      grid: grid,
      pages: [
        PrintPage(
          side: PageSide.front,
          // La bleue est posée après la rouge : sans découpe, son fond perdu
          // de 3 mm couvrirait le bord de la rouge.
          slots: [slot(0, '/red.png'), slot(1, '/blue.png')],
          cutMarks: const [],
        ),
      ],
      cardCount: 2,
    );
    const width = 2970; // 10 px par mm
    final out = img.decodePng(
      renderPageBytes(plan, 0, widthPx: width, read: (p) => files[p]!),
    )!;
    final scale = width / grid.pageWidth;
    (int, int, int) at(double xMm, double yMm) {
      final p = out.getPixel((xMm * scale).floor(), (yMm * scale).floor());
      return (p.r.toInt(), p.g.toInt(), p.b.toInt());
    }

    final red = grid.card(0, 0);
    final blue = grid.card(1, 0);
    final y = red.y + red.height / 2;
    expect(at(red.right - 0.3, y), (255, 0, 0), reason: 'bord de la rouge');
    expect(at(red.right + 0.3, y), (255, 0, 0), reason: 'fond perdu rouge');
    expect(at(blue.x - 0.3, y), (0, 0, 255), reason: 'fond perdu bleu');
    expect(at(blue.x + 0.3, y), (0, 0, 255), reason: 'bord de la bleue');
    // Pourtour : fond perdu entier.
    expect(at(red.x - 2.5, y), (255, 0, 0));
  });
}
