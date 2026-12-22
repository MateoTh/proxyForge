import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-132 R3 (AC-14) : le PDF trace les traits aux cartes selon leur
/// détail. Filet d'épaisseur w ; « Noir » et « Blanc » ont un liseré de la
/// même épaisseur de l'autre couleur, « Gris » n'en a pas. Dehors : filet
/// contre le bord, côté chute, liseré au-delà ; Dedans : le miroir, sur la
/// carte ; Les deux : centré sur le bord, liseré des deux côtés.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_ft132_'));
  tearDown(() => dir.deleteSync(recursive: true));

  const k = 72 / 25.4;
  final grid = PrintPlanner.grid(PaperSize.a4, Bleed.mm1);
  String f(double v) => v.toStringAsFixed(3);
  // Bord haut d'une carte : normale vers le haut, y PDF = (297 − 14,5) mm.
  const top = CutSegment(
    PointMm(8.5, 14.5),
    PointMm(11, 14.5),
    outward: PointMm(0, -1),
  );
  final x0 = f(8.5 * k);
  final y = (grid.pageHeight - 14.5) * k;

  Future<String> render(CornerMarkStyle style) async {
    final out = p.join(dir.path, 'marks.pdf');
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
            cornerMarks: const [top],
            cornerArcs: const [
              CornerArc(PointMm(11.2, 17.2), 2.7, CardCorner.topLeft),
            ],
            cornerStyle: style,
          ),
        ],
      ),
    );
    return latin1.decode(File(out).readAsBytesSync());
  }

  test('AC-14 - default: black 0,1 mm outside, white halo beyond', () async {
    final text = await render(const CornerMarkStyle());
    const w = 0.1 * k;
    expect(text, contains('1 G\n${f(2 * w)} w'), reason: 'liseré blanc');
    expect(text, contains('0 G\n${f(w)} w'), reason: 'filet noir');
    expect(text, contains('$x0 ${f(y + w)} m'), reason: 'liseré décalé de w');
    expect(text, contains('$x0 ${f(y + w / 2)} m'), reason: 'filet hors carte');
    expect(text, isNot(contains('$x0 ${f(y)} m')), reason: 'rien sur le bord');
    expect(
      text.indexOf('1 G\n${f(2 * w)} w'),
      lessThan(text.indexOf('0 G\n${f(w)} w')),
      reason: 'liseré dessous, filet dessus',
    );
  });

  test('AC-14 - inside mirrors the offsets onto the card', () async {
    final text = await render(
      const CornerMarkStyle(placement: CardMarkPlacement.inside, widthMm: 0.2),
    );
    const w = 0.2 * k;
    expect(text, contains('$x0 ${f(y - w)} m'));
    expect(text, contains('$x0 ${f(y - w / 2)} m'));
    // L'arc rentre dans le coin : rayon diminué.
    expect(text, contains('${f(11.2 * k - (2.7 * k - w / 2))} '));
  });

  test('AC-14 - both centres the mark on the edge, halo both sides', () async {
    final text = await render(
      const CornerMarkStyle(placement: CardMarkPlacement.both),
    );
    const w = 0.1 * k;
    expect(text, contains('1 G\n${f(3 * w)} w'));
    expect(text, contains('0 G\n${f(w)} w'));
    expect(text, contains('$x0 ${f(y)} m'));
  });

  test('AC-14 - gray has no halo, white has a black one', () async {
    const w = 0.1 * k;
    final gray = await render(const CornerMarkStyle(color: CardMarkColor.gray));
    expect(gray, contains('0.5 G\n${f(w)} w'));
    expect(gray, isNot(contains('1 G\n')));
    expect(gray, isNot(contains('\n0 G\n')));

    final white = await render(
      const CornerMarkStyle(color: CardMarkColor.white),
    );
    expect(
      white.indexOf('0 G\n${f(2 * w)} w'),
      lessThan(white.indexOf('1 G\n${f(w)} w')),
      reason: 'liseré noir dessous, filet blanc dessus',
    );
  });
}
