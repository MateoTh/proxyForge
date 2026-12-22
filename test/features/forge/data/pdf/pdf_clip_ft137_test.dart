import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/data/pdf/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-137 AC-6 : le fond perdu coupé au milieu d'un écart (M4) est un
/// rectangle de découpe posé avant l'image ; sans découpe, le flux est celui
/// d'avant FT-137.
void main() {
  const k = 72 / 25.4;
  String n(double v) => v.toStringAsFixed(3);

  final grid = PrintPlanner.customGrid(
    CustomLayout.copyOf(
      CutLayout.silhouette,
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      id: 's',
      name: 'S',
    ),
    Bleed.mm1,
  );

  PrintSlot slot(int column, {bool clip = true}) => PrintSlot(
    column: column,
    row: 0,
    tile: grid.tile(column, 0),
    card: grid.card(column, 0),
    imagePath: '/c/$column.png',
    clip: clip ? grid.clip(column, 0) : null,
  );

  Future<String> write(List<PrintSlot> slots) async {
    final out = BytesBuilder();
    await writePdfDocument(
      plan: PrintPlan(
        grid: grid,
        pages: [
          PrintPage(side: PageSide.front, slots: slots, cutMarks: const []),
        ],
        cardCount: slots.length,
      ),
      add: out.add,
      flatten: (
        String path,
        double bleed, {
        int quality = 92,
        ColorCorrection color = ColorCorrection.neutral,
      }) async => FlatJpeg(Uint8List.fromList([1, 2, 3]), 65, 90),
    );
    return latin1.decode(out.takeBytes());
  }

  test('AC-6 - la découpe précède l\'image, dans le même q … Q', () async {
    final pdf = await write([slot(1)]);
    final c = grid.clip(1, 0)!;
    final h = grid.pageHeight;
    final clip =
        '${n(c.x * k)} ${n((h - c.bottom) * k)} '
        '${n(c.width * k)} ${n(c.height * k)} re W n';
    final t = grid.tile(1, 0);
    final cm =
        '${n(t.width * k)} 0 0 ${n(t.height * k)} '
        '${n(t.x * k)} ${n((h - t.bottom) * k)} cm';
    expect(pdf, contains('q\n$clip\n$cm\n'));
  });

  test('AC-6 - sans découpe, pas de chemin de découpe', () async {
    final pdf = await write([slot(0, clip: false)]);
    expect(pdf, isNot(contains('re W n')));
  });
}
