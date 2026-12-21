import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_page_renderer.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/page_renderer.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-046 AC-4 : rendu d'une page du plan en pixels — fond blanc, image de
/// la carte, emplacement vide non dessiné. FT-131 AC-10 : l'image est
/// prolongée en miroir sur toute la tuile, plus de couleur de bordure. Le
/// cœur est pur : le lecteur de fichiers est injecté.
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
          ),
          PrintSlot(
            column: 1,
            row: 0,
            tile: grid.tile(1, 0),
            card: grid.card(1, 0),
            imagePath: null,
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
    // FT-131 : gouttière de fond perdu et coin de la tuile = reflet de
    // l'image (rouge), plus de couleur de bordure.
    final tile = grid.tile(0, 0);
    final gutter = at(tile.x + grid.bleed / 2, tile.y + tile.height / 2);
    expect((gutter.r, gutter.g, gutter.b), (255, 0, 0));
    final corner = at(tile.x + 0.5, tile.y + 0.5);
    expect((corner.r, corner.g, corner.b), (255, 0, 0));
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

  test('FT-056 AC-4 - an upside-down slot draws its image turned by 180°', () {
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

    PrintSlot slot(int column, {required bool upsideDown}) => PrintSlot(
      column: column,
      row: 0,
      tile: grid.tile(column, 0),
      card: grid.card(column, 0),
      imagePath: '/cache/corner.png',
      upsideDown: upsideDown,
    );
    final turnedPlan = PrintPlan(
      grid: grid,
      pages: [
        PrintPage(
          side: PageSide.back,
          slots: [slot(0, upsideDown: false), slot(1, upsideDown: true)],
          cutMarks: const [],
        ),
      ],
      cardCount: 2,
    );

    final bytes = renderPageBytes(
      turnedPlan,
      0,
      widthPx: 420,
      read: (_) => cornerPng(),
    );
    final out = img.decodePng(bytes)!;
    final scale = 420 / grid.pageWidth;
    img.Pixel at(double xMm, double yMm) =>
        out.getPixel((xMm * scale).floor(), (yMm * scale).floor());
    bool isBlue(img.Pixel p) => p.b > 200 && p.r < 50;
    bool isRed(img.Pixel p) => p.r > 200 && p.b < 50;

    // À l'endroit : le bleu reste en haut à gauche.
    final upright = grid.card(0, 0);
    expect(
      isBlue(at(upright.x + upright.width / 4, upright.y + upright.height / 4)),
      isTrue,
    );
    expect(
      isRed(
        at(
          upright.right - upright.width / 4,
          upright.bottom - upright.height / 4,
        ),
      ),
      isTrue,
    );

    // Tête en bas : le coin haut-gauche de la source arrive en bas à droite.
    final turned = grid.card(1, 0);
    expect(
      isRed(at(turned.x + turned.width / 4, turned.y + turned.height / 4)),
      isTrue,
    );
    expect(
      isBlue(
        at(turned.right - turned.width / 4, turned.bottom - turned.height / 4),
      ),
      isTrue,
    );
    // FT-131 AC-5 : le fond perdu tourne avec l'image — la gouttière droite,
    // en bas, prolonge le quart bleu arrivé en bas à droite ; la gouttière
    // gauche, en haut, prolonge le rouge.
    final tile = grid.tile(1, 0);
    expect(
      isBlue(at(tile.right - grid.bleed / 2, tile.bottom - tile.height / 8)),
      isTrue,
    );
    expect(
      isRed(at(tile.x + grid.bleed / 2, tile.y + tile.height / 8)),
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
