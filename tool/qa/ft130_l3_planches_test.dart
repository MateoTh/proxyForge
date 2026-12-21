// FT-130 L3 (Q1) : la planche couleur (A4) et la planche de calibrage
// (A4, Silhouette) écrites en PDF en français et en anglais, pour relire
// leurs textes. Hors suite : lancé à la main
// (`flutter test tool/qa/ft130_l3_planches_test.dart`), il écrit dans
// refs/langue-affichage/qa/l3/planches/.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pdf/native_pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/sheet_texts.dart';
import 'package:proxyforge/l10n/en/sheet_texts_en.dart';
import 'package:proxyforge/l10n/fr/sheet_texts_fr.dart';

const _out = 'refs/langue-affichage/qa/l3/planches';
final _image = File('refs/maquette/agrandir-img/otj_211.jpg').absolute.path;

void main() {
  setUpAll(() => Directory(_out).createSync(recursive: true));

  for (final (lang, SheetTexts texts) in [
    ('fr', const SheetTextsFr()),
    ('en', const SheetTextsEn()),
  ]) {
    final planner = PrintPlanner(texts: texts);
    test('colour sheet $lang', () async {
      await const NativePdfWriter().write(
        pdfPath: '$_out/planche-couleur-$lang.pdf',
        plan: planner.colorSheetPlan(
          const PrintSettings(paper: PaperSize.a4),
          rows: [
            ColorSheetRow('Sans', imagePath: _image),
            ColorSheetRow('×2', imagePath: _image, illustration: 40),
            ColorSheetRow('×4', missing: texts.upscaleUnavailable),
          ],
          border: BorderColor.black,
          title: 'Kambal, Profiteering Mayor (OTJ 211)',
          model: 'realesrgan-x4plus',
        ),
      );
    });
    test('calibration sheet $lang', () async {
      await const NativePdfWriter().write(
        pdfPath: '$_out/planche-calibrage-$lang.pdf',
        plan: planner.calibrationPlan(
          const PrintSettings(
            paper: PaperSize.a4,
            cutLayout: CutLayout.silhouette,
            duplex: Duplex.longEdge,
          ),
        ),
      );
    });
  }
}
