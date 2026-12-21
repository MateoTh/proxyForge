// FT-131 (cadrage) : prototypes de prolongement de l'image dans le fond
// perdu, partagés par les bancs desktop et web (sans dart:io). Écrits à
// partir de la description de Proxxied (dépôt sans licence déclarée : rien
// n'en est repris).
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// Les huit cartes d'essai de Matéo (2026-12-21) et leur `border_color`.
const List<(String, String, BorderColor)> cards = [
  ('sld-2665', 'Dark Ritual (SLD) 2665 — borderless', BorderColor.black),
  ('sld-820', 'Arcane Signet (SLD) 820 — borderless', BorderColor.black),
  ('slz-42', 'Go for the Throat (SLZ) 42 — black', BorderColor.black),
  (
    'afr-353~fr@gatherer',
    'Evolving Wilds (AFR) 353 — black',
    BorderColor.black,
  ),
  ('fdn-439', 'Llanowar Elves (FDN) 439 — white', BorderColor.white),
  ('ecl-400', 'Bloom Tender (ECL) 400 — white', BorderColor.white),
  ('unh-3', 'Bosom Buddy (UNH) 3 — silver', BorderColor.silver),
  ('sum-274', 'Sol Ring (SUM) 274 — white (témoin)', BorderColor.white),
];

enum Mode { mirror, stretch, auto }

/// Remplit les pixels transparents des quatre coins avec la couleur moyenne
/// du bord juste à côté de l'arrondi (bandes le long des deux bords).
img.Image fillCorners(img.Image src) {
  final w = src.width, h = src.height;
  final r = (w * 0.07).round(); // au-delà de l'arrondi (≈ 4,5 % de la largeur)
  final s = (w * 0.012).round().clamp(2, 50);
  final out = img.Image(width: w, height: h, numChannels: 3);
  final avg = <int>[];
  for (final (sx, sy) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
    var rr = 0, gg = 0, bb = 0, n = 0;
    void add(int x, int y) {
      final p = src.getPixel(x, y);
      if (p.a < 250) return;
      rr += p.r.toInt();
      gg += p.g.toInt();
      bb += p.b.toInt();
      n++;
    }

    for (var d = r; d < 2 * r; d++) {
      for (var e = 0; e < s; e++) {
        add(sx == 0 ? d : w - 1 - d, sy == 0 ? e : h - 1 - e);
        add(sx == 0 ? e : w - 1 - e, sy == 0 ? d : h - 1 - d);
      }
    }
    avg.add(n == 0 ? 0 : (rr ~/ n) << 16 | (gg ~/ n) << 8 | (bb ~/ n));
  }
  for (final p in src) {
    if (p.a >= 255) {
      out.setPixelRgb(p.x, p.y, p.r, p.g, p.b);
      continue;
    }
    // Le liseré anticrénelé de l'arrondi est sombre sur les PNG Scryfall :
    // tout pixel non opaque prend la couleur pleine.
    final c = avg[(p.x < w / 2 ? 0 : 1) + (p.y < h / 2 ? 0 : 2)];
    out.setPixelRgb(p.x, p.y, (c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF);
  }
  return out;
}

/// Bord gauche presque noir (≥ 70 % des pixels sous 30 sur les trois
/// canaux), lu à 0,5 % de la largeur.
bool darkEdge(img.Image im) {
  final x = (im.width * 0.005).round();
  var dark = 0;
  for (var y = 0; y < im.height; y++) {
    final p = im.getPixel(x, y);
    if (p.r < 30 && p.g < 30 && p.b < 30) dark++;
  }
  return dark / im.height >= 0.7;
}

/// Image agrandie de [b] pixels de chaque côté. Miroir : reflet de la carte
/// autour de son bord. Étirement : la tranche extérieure (≈ 1 % de la
/// largeur) étalée sur le fond perdu.
img.Image extend(img.Image im, int b, Mode mode) {
  final w = im.width, h = im.height;
  final m = mode == Mode.auto
      ? (darkEdge(im) ? Mode.stretch : Mode.mirror)
      : mode;
  final slice = (w * 8 / 750).round().clamp(1, w);
  int map(int v, int n) {
    if (v >= 0 && v < n) return v;
    final d = v < 0 ? -v : v - n + 1; // 1..b
    final off = m == Mode.mirror
        ? (d - 1).clamp(0, n - 1)
        : ((d - 1) * slice ~/ b).clamp(0, slice - 1);
    return v < 0 ? off : n - 1 - off;
  }

  final out = img.Image(width: w + 2 * b, height: h + 2 * b, numChannels: 3);
  final xs = [for (var x = -b; x < w + b; x++) map(x, w)];
  for (var y = -b; y < h + b; y++) {
    final sy = map(y, h);
    for (var i = 0; i < xs.length; i++) {
      final p = im.getPixel(xs[i], sy);
      out.setPixelRgb(i, y + b, p.r, p.g, p.b);
    }
  }
  return out;
}

img.Image decodeRgba(Uint8List bytes) =>
    img.decodeImage(bytes)!.convert(format: img.Format.uint8, numChannels: 4);

/// Fond perdu en pixels de l'image : même échelle que la carte.
int bleedPx(int width, double bleedMm) => (width * bleedMm / 63).round();

FlatJpeg prototypeFlatten(Uint8List bytes, double bleedMm, Mode mode) {
  final im = fillCorners(decodeRgba(bytes));
  final ext = extend(im, bleedPx(im.width, bleedMm), mode);
  return FlatJpeg(
    Uint8List.fromList(img.encodeJpg(ext, quality: 92)),
    ext.width,
    ext.height,
  );
}

PrintPlan sheet(List<(String, BorderColor)> images, {required bool extended}) {
  final g = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);
  final slots = <PrintSlot>[];
  var i = 0;
  for (var r = 0; r < g.rows; r++) {
    for (var c = 0; c < g.columns; c++) {
      final (path, color) = images[i++ % images.length];
      slots.add(
        PrintSlot(
          column: c,
          row: r,
          tile: g.tile(c, r),
          card: extended ? g.tile(c, r) : g.card(c, r),
          imagePath: path,
          bleedColor: color,
        ),
      );
    }
  }
  return PrintPlan(
    grid: g,
    pages: [PrintPage(side: PageSide.front, slots: slots, cutMarks: const [])],
    cardCount: slots.length,
  );
}
