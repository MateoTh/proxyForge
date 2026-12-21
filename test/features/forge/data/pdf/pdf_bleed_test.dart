import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/data/pdf/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-131 AC-3 et AC-5 : l'image (fond perdu compris) est posée sur la
/// tuile, sans aplat de couleur ; l'aplatissement reçoit la part de fond
/// perdu de l'emplacement.
void main() {
  const k = 72 / 25.4;
  String n(double v) => v.toStringAsFixed(3);

  final grid = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);

  PrintPlan planWith(List<PrintSlot> slots) => PrintPlan(
    grid: grid,
    pages: [PrintPage(side: PageSide.front, slots: slots, cutMarks: const [])],
    cardCount: slots.length,
  );

  PrintSlot slot(int column, {bool upsideDown = false}) => PrintSlot(
    column: column,
    row: 0,
    tile: grid.tile(column, 0),
    card: grid.card(column, 0),
    imagePath: '/c/$column.png',
    upsideDown: upsideDown,
  );

  Future<(String, List<double>)> write(PrintPlan plan) async {
    final out = BytesBuilder();
    final bleeds = <double>[];
    await writePdfDocument(
      plan: plan,
      add: out.add,
      flatten:
          (
            String path,
            double bleed, {
            int quality = 92,
            ColorCorrection color = ColorCorrection.neutral,
          }) async {
            bleeds.add(bleed);
            return FlatJpeg(Uint8List.fromList([1, 2, 3]), 69, 94);
          },
    );
    return (latin1.decode(out.takeBytes()), bleeds);
  }

  test('AC-3 - The image covers the tile, no colour fill', () async {
    final (pdf, bleeds) = await write(planWith([slot(0)]));

    expect(bleeds, [closeTo(3 / 63, 1e-9)]);
    final tile = grid.tile(0, 0);
    final h = grid.pageHeight;
    expect(
      pdf,
      contains(
        '${n(tile.width * k)} 0 0 ${n(tile.height * k)} '
        '${n(tile.x * k)} ${n((h - tile.bottom) * k)} cm',
      ),
    );
    expect(pdf, isNot(contains(' rg\n')));
  });

  test('AC-5 - An upside-down slot is turned inside its tile', () async {
    final (pdf, _) = await write(planWith([slot(1, upsideDown: true)]));

    final tile = grid.tile(1, 0);
    final h = grid.pageHeight;
    expect(
      pdf,
      contains(
        '-${n(tile.width * k)} 0 0 -${n(tile.height * k)} '
        '${n(tile.right * k)} ${n((h - tile.y) * k)} cm',
      ),
    );
  });

  test('AC-3 - One PDF image per file and bleed', () async {
    final plan = planWith([slot(0), slot(1)]);
    final (_, bleeds) = await write(plan);

    expect(bleeds, hasLength(2));
    expect(plan.uniqueImageCount, 2);
  });
}
