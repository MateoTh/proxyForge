import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-060 AC-4 : empreinte du PDF de référence, relevée sur le HEAD de départ
/// (7d750a7) avant toute modification de `lib/`. En `Neutre`, elle ne change
/// pas : même octets, JPEG sources passés tels quels, fonds perdus intacts.
/// FT-081 : relevée à nouveau (7929 → 7633 octets) — le verso ne porte plus
/// les 8 repères d'angle FT-057 (8 traits de 37 octets), rien d'autre.
/// FT-131 : relevée à nouveau (7633 → 7183 octets) — plus d'aplat de fond
/// perdu dans le contenu, les images (fond perdu compris) posées sur les
/// tuiles. Le passage direct des JPEG ne vaut plus qu'à 0 mm.
/// FT-132 : relevée à nouveau (même longueur) — traits aux cartes de 0,1 mm
/// (0,283 pt, liseré 0,567 pt) au lieu de 0,25 pt (Q2.2, AC-14).
const int referenceLength = 7183;
const String referenceDigest = '8c38f5415b272f90';

/// FNV-1a 64 bits : empreinte stable, sans dépendance.
String fnv1a(Uint8List bytes) {
  var h = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final b in bytes) {
    h = ((h ^ BigInt.from(b)) * prime) & mask;
  }
  return h.toRadixString(16).padLeft(16, '0');
}

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  late Directory dir;
  late String jpgFront;
  late String pngFront;
  late String tokenPng;
  late String backJpg;

  String write(String name, List<int> bytes) {
    final path = p.join(dir.path, name);
    File(path).writeAsBytesSync(bytes);
    return path;
  }

  List<int> pngAlpha(int r, int g, int b) {
    final im = img.Image(width: 16, height: 16, numChannels: 4)
      ..clear(img.ColorRgba8(r, g, b, 255));
    im.setPixelRgba(0, 0, 0, 0, 0, 0);
    return img.encodePng(im);
  }

  List<int> jpg(int r, int g, int b) => img.encodeJpg(
    img.Image(width: 16, height: 16, numChannels: 3)
      ..clear(img.ColorRgb8(r, g, b)),
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_color_');
    jpgFront = write('kambal.jpg', jpg(160, 100, 80));
    pngFront = write('gold.png', pngAlpha(90, 140, 200));
    tokenPng = write('token.png', pngAlpha(30, 180, 60));
    backJpg = write('back.jpg', jpg(40, 40, 40));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Plan de référence : une carte JPEG à bordure noire, une carte PNG alpha à
  /// bordure dorée, un jeton, un dos JPEG ; A4 1 mm, recto-verso bord long.
  PrintPlan referencePlan({
    ColorPreset preset = ColorPreset.neutral,
    Bleed bleed = Bleed.mm1,
  }) {
    final kambal = ResolvedCard(
      key: const CardKey('otj-211'),
      name: 'Kambal',
      faces: [face(FaceSide.front)],
    );
    final gold = ResolvedCard(
      key: const CardKey('c21-336'),
      name: 'Gold',
      faces: [face(FaceSide.front)],
    );
    final token = ResolvedCard(
      key: const CardKey('totj-4'),
      name: 'Treasure',
      faces: [face(FaceSide.front)],
      kind: CardKind.token,
    );
    return const PrintPlanner().plan(
      entries: const [
        DeckEntry(qty: 1, name: 'Kambal', setCode: 'otj', number: '211'),
        DeckEntry(qty: 1, name: 'Gold', setCode: 'c21', number: '336'),
        DeckEntry(qty: 1, name: 'Treasure', setCode: 'totj', number: '4'),
      ],
      resolved: {kambal.key: kambal, gold.key: gold, token.key: token},
      images: {
        (kambal.key, FaceSide.front): jpgFront,
        (gold.key, FaceSide.front): pngFront,
        (token.key, FaceSide.front): tokenPng,
      },
      settings: PrintSettings(
        paper: PaperSize.a4,
        bleed: bleed,
        backImagePath: backJpg,
        colorPreset: preset,
      ),
    );
  }

  test('AC-4 - Neutral writes the same PDF as the starting HEAD', () async {
    final out = p.join(dir.path, 'ref.pdf');
    await const NativePdfWriter().write(pdfPath: out, plan: referencePlan());
    final bytes = File(out).readAsBytesSync();

    expect(bytes.length, referenceLength);
    expect(fnv1a(bytes), referenceDigest);
  });

  test('AC-4 - Neutral, no bleed: JPEG sources byte for byte', () async {
    // FT-131 : sans fond perdu, un JPEG n'a rien à prolonger.
    final out = p.join(dir.path, 'ref.pdf');
    await const NativePdfWriter().write(
      pdfPath: out,
      plan: referencePlan(bleed: Bleed.none),
    );
    final text = latin1.decode(File(out).readAsBytesSync());

    for (final source in [jpgFront, backJpg]) {
      final raw = latin1.decode(File(source).readAsBytesSync());
      expect(text.contains(raw), isTrue, reason: p.basename(source));
    }
  });

  /// Images JPEG embarquées, dans l'ordre du fichier.
  List<img.Image> embedded(Uint8List pdf) {
    final text = latin1.decode(pdf);
    final out = <img.Image>[];
    var from = 0;
    while (true) {
      final at = text.indexOf('/DCTDecode', from);
      if (at < 0) break;
      final start = text.indexOf('stream\n', at) + 'stream\n'.length;
      final end = text.indexOf('\nendstream', start);
      out.add(img.decodeJpg(pdf.sublist(start, end))!);
      from = end;
    }
    return out;
  }

  void expectNear(img.Pixel px, (int, int, int) rgb, {int tolerance = 4}) {
    expect((px.r - rgb.$1).abs(), lessThanOrEqualTo(tolerance), reason: '$rgb');
    expect((px.g - rgb.$2).abs(), lessThanOrEqualTo(tolerance), reason: '$rgb');
    expect((px.b - rgb.$3).abs(), lessThanOrEqualTo(tolerance), reason: '$rgb');
  }

  test('AC-3 - Corrected images are decoded, corrected and re-encoded', () async {
    final out = p.join(dir.path, 'vivid.pdf');
    await const NativePdfWriter().write(
      pdfPath: out,
      plan: referencePlan(preset: ColorPreset.vivid),
    );
    final bytes = File(out).readAsBytesSync();
    final text = latin1.decode(bytes);
    for (final source in [jpgFront, backJpg]) {
      final raw = latin1.decode(File(source).readAsBytesSync());
      expect(text.contains(raw), isFalse, reason: p.basename(source));
    }
    final images = embedded(bytes);
    // Kambal JPEG (160,100,80), carte PNG (90,140,200), jeton, dos (40,40,40).
    expect(images, hasLength(4));
    expectNear(images[0].getPixel(8, 8), (189, 109, 82));
    expectNear(images[1].getPixel(8, 8), (89, 154, 231));
    expectNear(images[3].getPixel(8, 8), (51, 51, 51));
  });

  test('FT-131 AC-6 - The bleed is in the corrected image, no fill', () async {
    final out = p.join(dir.path, 'vivid.pdf');
    await const NativePdfWriter().write(
      pdfPath: out,
      plan: referencePlan(preset: ColorPreset.vivid),
    );
    final bytes = File(out).readAsBytesSync();
    // Plus aucun aplat de couleur sous les cartes.
    expect(latin1.decode(bytes), isNot(contains(' rg\n')));
    // Carte PNG (90,140,200), coin (0,0) transparent : il prend le bord
    // voisin, corrigé comme le reste.
    expectNear(embedded(bytes)[1].getPixel(0, 0), (89, 154, 231));
  });

  test('AC-3 - A transparent PNG corner takes the corrected border', () {
    // FT-131 : le coin prend la couleur du bord voisin (or), puis la
    // correction s'applique comme au reste de l'image.
    final im = img.Image(width: 100, height: 100, numChannels: 4)
      ..clear(img.ColorRgba8(0xD4, 0xAF, 0x37, 255));
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 4; x++) {
        im.setPixelRgba(x, y, 0, 0, 0, 0);
      }
    }
    final flat = flattenBytes(
      Uint8List.fromList(img.encodePng(im)),
      0,
      color: ColorPreset.bright.fixed!,
    );
    expectNear(img.decodeJpg(flat.bytes)!.getPixel(1, 1), (224, 184, 53));
  });

  test('AC-3 - A neutral JPEG passes through the flattener untouched', () {
    final source = File(jpgFront).readAsBytesSync();
    expect(flattenBytes(source, 0).bytes, same(source));
    expect(
      flattenBytes(source, 0, color: ColorPreset.vivid.fixed!).bytes,
      isNot(same(source)),
    );
  });

  test('AC-9 - Page texts are written in WinAnsi', () async {
    final base = referencePlan();
    final page = base.pages.first;
    final plan = PrintPlan(
      grid: base.grid,
      cardCount: 0,
      pages: [
        PrintPage(
          side: PageSide.front,
          slots: const [],
          cutMarks: const [],
          texts: const [
            PageText(
              x: 10,
              y: 12,
              size: 12,
              text: 'proxyforge — Planche couleur · Nadier’s 63 × 88 é (ok) ✓',
            ),
            PageText(x: 200, y: 12, size: 8, text: 'fin', anchorEnd: true),
          ],
        ),
      ],
    );
    expect(page.texts, isEmpty, reason: 'le tirage réel ne porte aucun texte');
    final out = p.join(dir.path, 'texts.pdf');
    await const NativePdfWriter().write(pdfPath: out, plan: plan);
    final bytes = File(out).readAsBytesSync();
    final text = latin1.decode(bytes);
    expect(
      text,
      contains(
        r'(proxyforge \227 Planche couleur '
        '· Nadier\\222s 63 × 88 é \\(ok\\) ?) Tj',
      ),
    );
    expect(text, contains('/F1 12.000 Tf'));
    expect(text, contains('(fin) Tj'));
  });

  test(
    'FT-066 AC-5 - Swatches are painted in their own colour space',
    () async {
      final base = referencePlan();
      final plan = PrintPlan(
        grid: base.grid,
        cardCount: 0,
        pages: const [
          PrintPage(
            side: PageSide.front,
            slots: [],
            cutMarks: [],
            swatches: [
              PageSwatch(
                rect: RectMm(10, 20, 14, 8),
                space: SwatchSpace.gray,
                values: [0.5],
              ),
              PageSwatch(
                rect: RectMm(30, 20, 14, 8),
                space: SwatchSpace.cmyk,
                values: [0, 0, 0, 1],
              ),
              PageSwatch(
                rect: RectMm(50, 20, 14, 8),
                space: SwatchSpace.rgb,
                values: [1, 0, 0],
              ),
            ],
            texts: [PageText(x: 10, y: 40, size: 8, text: 'noir')],
          ),
        ],
      );
      final out = p.join(dir.path, 'swatches.pdf');
      await const NativePdfWriter().write(pdfPath: out, plan: plan);
      final text = latin1.decode(File(out).readAsBytesSync());
      expect(text, contains('0.500 g'));
      expect(text, contains('0.000 0.000 0.000 1.000 k'));
      expect(text, contains('1.000 0.000 0.000 rg'));
      expect(RegExp(r' re\nf').allMatches(text), hasLength(3));
      // Isolées dans q … Q : le texte ne reprend pas la dernière couleur.
      final painted = text.indexOf('1.000 0.000 0.000 rg');
      expect(text.indexOf('Q\nBT', painted), greaterThan(painted));
      expect(text.lastIndexOf('q\n', painted), greaterThanOrEqualTo(0));
    },
  );

  test('FT-068 AC-3 - A boxed text sits on a white box, in black', () async {
    final base = referencePlan();
    final plan = PrintPlan(
      grid: base.grid,
      cardCount: 0,
      pages: const [
        PrintPage(
          side: PageSide.front,
          slots: [],
          cutMarks: [],
          texts: [PageText(x: 10, y: 40, size: 5, text: 'Tons 0', boxed: true)],
        ),
      ],
    );
    final out = p.join(dir.path, 'boxed.pdf');
    await const NativePdfWriter().write(pdfPath: out, plan: plan);
    final text = latin1.decode(File(out).readAsBytesSync());
    final box = text.indexOf('q\n1 g\n');
    expect(box, greaterThanOrEqualTo(0));
    final fill = text.indexOf(' re\nf\nQ\n', box);
    expect(fill, greaterThan(box));
    expect(text.indexOf('(Tons 0) Tj', fill), greaterThan(fill));
  });
}
