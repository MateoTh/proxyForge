import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  late Directory dir;
  late String frontPng;
  late String dfcPng;
  late String dfcBackPng;
  late String backJpg;

  List<int> png(int r, int g, int b) {
    final im = img.Image(width: 16, height: 16, numChannels: 4)
      ..clear(img.ColorRgba8(r, g, b, 255));
    im.setPixelRgba(0, 0, 0, 0, 0, 0);
    return img.encodePng(im);
  }

  String write(String name, List<int> bytes) {
    final path = p.join(dir.path, name);
    File(path).writeAsBytesSync(bytes);
    return path;
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_pdf_');
    frontPng = write('bolt.png', png(255, 0, 0));
    dfcPng = write('dfc.png', png(0, 255, 0));
    dfcBackPng = write('dfc-back.png', png(0, 0, 255));
    backJpg = write(
      'back.jpg',
      img.encodeJpg(
        img.Image(width: 16, height: 16, numChannels: 3)
          ..clear(img.ColorRgb8(40, 40, 40)),
      ),
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// 2 × Bolt + 1 DFC, A4 1 mm, recto-verso bord long, dos `back.jpg` :
  /// recto [Bolt, Bolt, DFC], verso (miroir) [DFC verso, dos, dos].
  PrintPlan plan({
    Bleed bleed = Bleed.mm1,
    String? backImage,
    Duplex duplex = Duplex.longEdge,
  }) {
    final bolt = ResolvedCard(
      key: const CardKey('2ed-162'),
      name: 'Lightning Bolt',
      faces: [face(FaceSide.front)],
    );
    final dfc = ResolvedCard(
      key: const CardKey('isd-51'),
      name: 'Delver',
      faces: [face(FaceSide.front), face(FaceSide.back)],
    );
    return const PrintPlanner().plan(
      entries: const [
        DeckEntry(
          qty: 2,
          name: 'Lightning Bolt',
          setCode: '2ed',
          number: '162',
        ),
        DeckEntry(qty: 1, name: 'Delver', setCode: 'isd', number: '51'),
      ],
      resolved: {bolt.key: bolt, dfc.key: dfc},
      images: {
        (bolt.key, FaceSide.front): frontPng,
        (dfc.key, FaceSide.front): dfcPng,
        (dfc.key, FaceSide.back): dfcBackPng,
      },
      settings: PrintSettings(
        paper: PaperSize.a4,
        bleed: bleed,
        duplex: duplex,
        cutMarks: CutMarks.front,
        backImagePath: backImage ?? backJpg,
      ),
    );
  }

  int count(String text, Pattern pattern) => pattern.allMatches(text).length;

  test('AC-3 - Structure of a two-page duplex PDF', () async {
    final out = p.join(dir.path, 'out', 'deck.pdf');
    final progress = <(int, int)>[];
    final writer = const NativePdfWriter();

    final result = await writer.write(
      pdfPath: out,
      plan: plan(),
      onProgress: (done, total) => progress.add((done, total)),
    );

    final bytes = File(out).readAsBytesSync();
    final text = latin1.decode(bytes);
    expect(result.path, out);
    expect(result.pageCount, 2);
    expect(result.duplexPages, 2, reason: 'FT-015');
    expect(result.bytes, bytes.length);
    expect(text, startsWith('%PDF-1.4\n'));
    expect(text.trimRight(), endsWith('%%EOF'));

    // 4 images uniques : bolt, dfc, dfc-back, back.jpg (toutes sur noir).
    expect(count(text, RegExp(r'/Type /Page\b(?!s)')), 2);
    expect(count(text, '/Subtype /Image'), 4);
    expect(count(text, '/DCTDecode'), 4);
    // 6 emplacements non vides : 3 recto + 3 verso.
    expect(count(text, RegExp(r' Do\b')), 6);
    // FT-131 : plus de tuile colorée, l'image porte son fond perdu.
    expect(count(text, RegExp(r' re\nf\b')), 0);
    expect(count(text, '(Verso) Tj'), 1);
    // Traits de coupe au recto seulement : A4 1 mm 3 × 3 → 12 + 12 segments
    // de marge (les 4 repères d'angle FT-057 en font partie), plus les traits
    // de coin (FT-013) : 3 cartes × 8, tracés deux fois (halo blanc puis
    // noir) → 24 + 48. FT-081 : le verso ne porte plus aucun trait.
    expect(count(text, RegExp(r' l\nS\b')), 72);
    expect(count(text, '\n1 G\n'), 1, reason: 'halo blanc, page recto');
    // FT-132 : traits aux cartes de 0,1 mm (0,283 pt), liseré de même
    // épaisseur au-delà (tracé à 0,567 pt) ; marges inchangées à 0,25 pt.
    expect(count(text, '\n0.567 w\n'), 1, reason: 'liseré blanc des coins');
    expect(count(text, '\n0.283 w\n'), 1, reason: 'filet noir des coins');
    expect(count(text, '\n0.250 w\n'), 1, reason: 'traits de marge');
    final draws = RegExp(r' Do\n').allMatches(text).toList();
    expect(
      draws[2].start,
      lessThan(text.indexOf('\n1 G\n')),
      reason: 'les coins passent au-dessus des images du recto',
    );
    expect(text, contains('/BaseFont /Helvetica'));
    expect(text, contains('/MediaBox [0 0 595.276 841.890]'));
    expect(progress, [(1, 4), (2, 4), (3, 4), (4, 4)]);

    // xref : chaque décalage tombe sur « N 0 obj ».
    final startxref = RegExp(r'startxref\n(\d+)\n%%EOF').firstMatch(text)!;
    final xrefOffset = int.parse(startxref.group(1)!);
    expect(text.substring(xrefOffset), startsWith('xref\n0 '));
    final size = int.parse(
      RegExp(r'xref\n0 (\d+)\n')
          .firstMatch(text.substring(xrefOffset))!
          .group(1)!,
    );
    final entries = RegExp(r'(\d{10}) (\d{5}) ([nf]) \n')
        .allMatches(text.substring(xrefOffset))
        .toList();
    expect(entries, hasLength(size));
    for (var i = 1; i < size; i++) {
      final offset = int.parse(entries[i].group(1)!);
      expect(
        text.substring(offset),
        startsWith('$i 0 obj\n'),
        reason: 'object $i',
      );
    }
    expect(text, contains('/Size $size'));
    expect(File('$out.part').existsSync(), isFalse);
  });

  test(
    'AC-4 (FT-052) - Corner marks are drawn outside the finished edge',
    () async {
      final out = p.join(dir.path, 'deck.pdf');
      await const NativePdfWriter().write(pdfPath: out, plan: plan());

      final text = latin1.decode(File(out).readAsBytesSync());
      // A4 1 mm : carte (0,0) = (8.5, 14.5)-(71.5, 102.5), page haute de 297.
      // Bord haut → x = 8.5 mm = 24.094 pt, y = (297 - 14.5) mm = 800.787 pt.
      // La normale sort vers le haut : le y PDF augmente du décalage.
      expect(
        text,
        contains('24.094 801.071 m\n31.181 801.071 l'),
        reason: 'liseré blanc décalé de 0,1 mm (FT-132)',
      );
      expect(
        text,
        contains('24.094 800.929 m\n31.181 800.929 l'),
        reason: 'filet noir décalé de 0,05 mm (FT-132)',
      );
      expect(
        text,
        isNot(contains('24.094 800.787 m')),
        reason: 'plus rien sur le bord fini',
      );
      // Bord gauche → la normale sort vers la gauche : le x PDF diminue.
      expect(
        text,
        contains('23.811 800.787 m'),
        reason: 'halo blanc du bord gauche',
      );
      expect(
        text,
        contains('23.953 800.787 m'),
        reason: 'cœur noir du bord gauche',
      );
      // Les traits de marge restent centrés sur le bord de carte (aucun décalage).
      expect(
        text,
        contains('24.094 841.890 m'),
        reason: 'trait de marge, bord haut de la feuille',
      );
    },
  );

  test('FT-056 AC-3 - Backs on a horizontal hinge are drawn upside down in their cell', () async {
    final upright = RegExp(
      r'^[\d.]+ 0 0 [\d.]+ [\d.]+ [\d.]+ cm$',
      multiLine: true,
    );
    final turned = RegExp(
      r'^-[\d.]+ 0 0 -[\d.]+ [\d.]+ [\d.]+ cm$',
      multiLine: true,
    );
    final out = p.join(dir.path, 'deck.pdf');

    // A4 1 mm portrait, bord long = charnière verticale : rien ne tourne.
    await const NativePdfWriter().write(pdfPath: out, plan: plan());
    var text = latin1.decode(File(out).readAsBytesSync());
    expect(count(text, upright), 6);
    expect(count(text, turned), 0);

    // Bord court = charnière horizontale : les trois versos, en ligne 2,
    // sont posés dans le même rectangle avec la matrice inversée.
    await const NativePdfWriter().write(
      pdfPath: out,
      plan: plan(duplex: Duplex.shortEdge),
    );
    text = latin1.decode(File(out).readAsBytesSync());
    expect(count(text, upright), 3, reason: 'les trois rectos');
    expect(count(text, turned), 3, reason: 'les trois versos');
    // FT-131 : l'image (fond perdu compris) couvre la tuile.
    // Recto (0,0) : tuile (7.5, 13.5)-(72.5, 103.5) mm, page haute de 297.
    expect(text, contains('184.252 0 0 255.118 21.260 548.504 cm'));
    // Verso (0,2) : tuile (7.5, 193.5)-(72.5, 283.5) mm ; l'image est ancrée
    // au coin opposé (x + w, y + h).
    expect(text, contains('-184.252 0 0 -255.118 205.512 293.386 cm'));
    // Plus de tuile colorée ; emplacements inchangés.
    expect(count(text, RegExp(r' re\nf\b')), 0);
    expect(count(text, RegExp(r' Do\b')), 6);
    expect(count(text, RegExp(r' l\nS\b')), 72);
  });

  test(
    'FT-057 AC-4 - The calibration sheet carries marks but no image at all',
    () async {
      final out = p.join(dir.path, 'calibrage.pdf');
      const settings = PrintSettings(
        paper: PaperSize.a3,
        bleed: Bleed.mm1,
        duplex: Duplex.longEdge,
      );
      final plan = const PrintPlanner().calibrationPlan(settings);

      final result = await const NativePdfWriter().write(
        pdfPath: out,
        plan: plan,
      );
      final text = latin1.decode(File(out).readAsBytesSync());

      expect(result.pageCount, 2);
      expect(count(text, RegExp(r'/Type /Page\b(?!s)')), 2);
      // Aucune carte : ni objet image, ni pose d'image, ni fond perdu.
      expect(text, isNot(contains('/Subtype /Image')));
      expect(count(text, RegExp(r' Do\b')), 0);
      expect(count(text, RegExp(r' re\nf\b')), 0);
      expect(count(text, '(Verso) Tj'), 1);
      // L'écrivain trace exactement ce que le plan porte : traits de marge
      // (repères compris) et traits de coin, ces derniers deux fois (FT-013).
      final expected = plan.pages.fold<int>(
        0,
        (n, page) => n + page.cutMarks.length + 2 * page.cornerMarks.length,
      );
      expect(expected, greaterThan(0));
      expect(count(text, RegExp(r' l\nS\b')), expected);
    },
  );

  test('AC-3 - Overwrites, zero bleed draws no rectangle', () async {
    final out = p.join(dir.path, 'deck.pdf');
    const writer = NativePdfWriter();
    await writer.write(pdfPath: out, plan: plan());

    final again = await writer.write(
      pdfPath: out,
      plan: plan(bleed: Bleed.none),
    );

    final text = latin1.decode(File(out).readAsBytesSync());
    expect(again.pageCount, 2);
    expect(count(text, RegExp(r' re\nf\b')), 0);
    expect(count(text, RegExp(r' Do\b')), 6);
    expect(
      Directory(dir.path).listSync().where((f) => f.path.endsWith('.part')),
      isEmpty,
    );
  });

  test(
    'AC-3 - An unreadable image fails the write and leaves no .part',
    () async {
      final out = p.join(dir.path, 'deck.pdf');
      const writer = NativePdfWriter();

      await expectLater(
        writer.write(
          pdfPath: out,
          plan: plan(backImage: p.join(dir.path, 'missing.jpg')),
        ),
        throwsA(isA<Exception>()),
      );

      expect(File('$out.part').existsSync(), isFalse);
      expect(File(out).existsSync(), isFalse);
    },
  );

  test('FT-058 AC-4 - A dashed cut segment emits a dash pattern', () async {
    final out = p.join(dir.path, 'dash.pdf');
    final grid = PrintPlanner.grid(
      PaperSize.a4,
      Bleed.mm1,
      layout: CutLayout.press,
    );
    await const NativePdfWriter().write(
      pdfPath: out,
      plan: PrintPlan(
        grid: grid,
        cardCount: 0,
        pages: [
          PrintPage(
            side: PageSide.front,
            slots: const [],
            cutMarks: const [
              CutSegment(PointMm(0, 103), PointMm(297, 103), dashed: true),
            ],
          ),
        ],
      ),
    );
    final text = latin1.decode(File(out).readAsBytesSync());
    expect(text, contains('[3 2] 0 d'));
    expect(text, contains('[] 0 d'));
  });

  test(
    'FT-059 AC-3 - A corner arc is drawn as Bézier curves, halo then core',
    () async {
      final out = p.join(dir.path, 'arc.pdf');
      final grid = PrintPlanner.grid(PaperSize.a4, Bleed.mm1);
      await const NativePdfWriter().write(
        pdfPath: out,
        plan: PrintPlan(
          grid: grid,
          cardCount: 0,
          pages: [
            PrintPage(
              side: PageSide.front,
              slots: const [],
              cutMarks: const [],
              cornerArcs: const [
                CornerArc(PointMm(11.2, 17.2), 2.7, CardCorner.topLeft),
              ],
            ),
          ],
        ),
      );
      final text = latin1.decode(File(out).readAsBytesSync());
      const k = 72 / 25.4;
      final cx = 11.2 * k;
      final cy = (grid.pageHeight - 17.2) * k;
      String f(double v) => v.toStringAsFixed(3);
      // Haut-gauche : de (cx − r, cy) vers (cx, cy + r) dans le repère PDF.
      // FT-132 : liseré décalé de w, filet de w / 2 (w = 0,1 mm).
      for (final off in [0.1 * k, 0.05 * k]) {
        final r = 2.7 * k + off;
        expect(text, contains('${f(cx - r)} ${f(cy)} m'), reason: 'off $off');
        expect(
          text,
          contains(
            '${f(cx - r)} ${f(cy + 0.5523 * r)} '
            '${f(cx - 0.5523 * r)} ${f(cy + r)} ${f(cx)} ${f(cy + r)} c',
          ),
          reason: 'off $off',
        );
      }
      final halo = text.indexOf('1 G\n0.567 w');
      final core = text.indexOf('0 G\n0.283 w');
      expect(halo, isNonNegative);
      expect(core, greaterThan(halo));
    },
  );

  group('FT-081 AC-5 - Repères Silhouette', () {
    test(
      'Chaque rectangle est peint en noir plein, isolé dans q … Q',
      () async {
        final out = p.join(dir.path, 'silhouette.pdf');
        final grid = PrintPlanner.grid(
          PaperSize.a4,
          Bleed.mm1,
          layout: CutLayout.silhouette,
        );
        await const NativePdfWriter().write(
          pdfPath: out,
          plan: PrintPlan(
            grid: grid,
            cardCount: 0,
            pages: [
              PrintPage(
                side: PageSide.front,
                slots: const [],
                cutMarks: const [],
                registrationFills: const [
                  RectMm(9.5, 9.5, 6, 6),
                  RectMm(9.5, 199.5, 9.9, 1),
                ],
              ),
            ],
          ),
        );
        final text = latin1.decode(File(out).readAsBytesSync());
        // Page paysage haute de 210 mm : y PDF = (210 − bas) × 72 / 25,4.
        expect(
          text,
          contains(
            'q\n0 g\n'
            '26.929 551.339 17.008 17.008 re\nf\n'
            '26.929 26.929 28.063 2.835 re\nf\n'
            'Q',
          ),
        );
        expect(text, contains('/MediaBox [0 0 841.890 595.276]'));
      },
    );

    test('Une page sans repère ne peint aucun noir plein', () async {
      final out = p.join(dir.path, 'deck.pdf');
      await const NativePdfWriter().write(pdfPath: out, plan: plan());
      final text = latin1.decode(File(out).readAsBytesSync());
      expect(text, isNot(contains('\n0 g\n')));
    });

    test('Le nom du gabarit est écrit sur le recto', () async {
      final out = p.join(dir.path, 'silhouette.pdf');
      final bolt = ResolvedCard(
        key: const CardKey('2ed-162'),
        name: 'Lightning Bolt',
        faces: [face(FaceSide.front)],
      );
      await const NativePdfWriter().write(
        pdfPath: out,
        plan: const PrintPlanner().plan(
          entries: const [
            DeckEntry(
              qty: 1,
              name: 'Lightning Bolt',
              setCode: '2ed',
              number: '162',
            ),
          ],
          resolved: {bolt.key: bolt},
          images: {(bolt.key, FaceSide.front): frontPng},
          settings: const PrintSettings(
            paper: PaperSize.a4,
            duplex: Duplex.off,
            cutLayout: CutLayout.silhouette,
          ),
        ),
      );
      final text = latin1.decode(File(out).readAsBytesSync());
      expect(text, contains('a4-standard-v5.studio3'));
      expect(
        count(text, RegExp(r' re\nf\b')),
        5,
        reason: '5 repères (FT-131 : plus de tuile colorée)',
      );
      expect(count(text, RegExp(r' l\nS\b')), 0, reason: 'aucun trait');
    });
  });
}
