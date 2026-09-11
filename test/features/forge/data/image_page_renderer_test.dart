import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_page_renderer.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/page_renderer.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-046 AC-4 : rendu d'une page du plan en pixels — fond blanc, tuile de
/// fond perdu à sa couleur, image de la carte dans `card`, emplacement vide
/// non dessiné. Le cœur est pur : le lecteur de fichiers est injecté.
void main() {
  Uint8List redPng() {
    final im = img.Image(width: 10, height: 14);
    img.fill(im, color: img.ColorRgb8(255, 0, 0));
    return Uint8List.fromList(img.encodePng(im));
  }

  final grid = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);
  final plan = PrintPlan(
    grid: grid,
    pages: [
      PrintPage(
        side: PageSide.front,
        slots: [
          PrintSlot(
            column: 0,
            row: 0,
            tile: grid.tile(0, 0),
            card: grid.card(0, 0),
            imagePath: '/cache/red.png',
            bleedColor: BorderColor.black,
          ),
          PrintSlot(
            column: 1,
            row: 0,
            tile: grid.tile(1, 0),
            card: grid.card(1, 0),
            imagePath: null,
            bleedColor: BorderColor.black,
          ),
        ],
        cutMarks: const [],
      ),
    ],
    cardCount: 1,
  );

  test('AC-4 - a page renders white with bleed tiles and card images', () {
    final bytes = renderPageBytes(
      plan,
      0,
      widthPx: 210,
      read: (path) {
        expect(path, '/cache/red.png');
        return redPng();
      },
    );

    final out = img.decodePng(bytes)!;
    expect(out.width, 210);
    // Hauteur au ratio du papier, quelle que soit l'orientation choisie par
    // le planificateur pour ce fond perdu.
    expect(out.height, (210 * grid.pageHeight / grid.pageWidth).round());
    final scale = 210 / grid.pageWidth;
    img.Pixel at(double xMm, double yMm) =>
        out.getPixel((xMm * scale).floor(), (yMm * scale).floor());
    bool isWhite(img.Pixel p) => p.r == 255 && p.g == 255 && p.b == 255;

    // Marge de la feuille : blanc.
    expect(isWhite(at(1, 1)), isTrue);
    // Gouttière de fond perdu de la première tuile : noir.
    final tile = grid.tile(0, 0);
    final gutter = at(tile.x + grid.bleed / 2, tile.y + tile.height / 2);
    expect(gutter.r, 0);
    expect(gutter.g, 0);
    expect(gutter.b, 0);
    // Centre de la carte : rouge.
    final card = grid.card(0, 0);
    final centre = at(card.x + card.width / 2, card.y + card.height / 2);
    expect(centre.r, 255);
    expect(centre.g, 0);
    expect(centre.b, 0);
    // Emplacement vide : rien n'est dessiné (ni fond perdu, ni image).
    final empty = grid.card(1, 0);
    expect(
      isWhite(at(empty.x + empty.width / 2, empty.y + empty.height / 2)),
      isTrue,
    );
    final emptyGutter = grid.tile(1, 0);
    expect(
      isWhite(at(emptyGutter.x + grid.bleed / 2, emptyGutter.y + 20)),
      isTrue,
    );
  });

  test('AC-4 - a landscape grid renders a landscape thumbnail', () {
    final landscape = PrintPlanner.grid(
      PaperSize.a4,
      Bleed.none,
      orientation: PageOrientation.landscape,
    );
    final bytes = renderPageBytes(
      PrintPlan(
        grid: landscape,
        pages: const [PrintPage(side: PageSide.front, slots: [], cutMarks: [])],
        cardCount: 0,
      ),
      0,
      widthPx: 297,
      read: (_) => throw StateError('no image expected'),
    );

    final out = img.decodePng(bytes)!;
    expect(out.width, 297);
    expect(out.height, 210);
  });

  test('AC-4 - ImagePageRenderer implements the port', () {
    expect(const ImagePageRenderer(), isA<PageRenderer>());
  });
}
