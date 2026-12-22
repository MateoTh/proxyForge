// FT-130 (Q1) : l'anglais des planches couleur et de calibrage (glossaire
// A4 : color sheet, calibration sheet ; typographie A8 : `100%`).
import '../../features/forge/domain/color_correction.dart';
import '../../features/forge/domain/sheet_texts.dart';

class SheetTextsEn implements SheetTexts {
  const SheetTextsEn();

  static String _signed(int v) => v == 0 ? '0' : '+$v';

  @override
  String get backLabel => 'Back';

  @override
  String silhouetteTemplate(String template, String what, String half) =>
      'Silhouette template $template · $what$half';
  @override
  String silhouetteCutFile(String name, String what, String half) =>
      'Cut file “$name” · $what$half';
  @override
  String silhouetteSheet(int number) => 'sheet $number';
  @override
  String get silhouetteCalibration => 'calibration';
  @override
  String get halfTop => ' top';
  @override
  String get halfBottom => ' bottom';

  @override
  String colorSheetHeader(String title) => 'proxyforge — Color sheet · $title';
  @override
  String get columnNeutral => 'Neutral';
  @override
  String get columnBright => 'Bright';
  @override
  String get columnVivid => 'Vivid';
  @override
  String get columnCurrent => 'Current';
  @override
  String columnHeader(String name, ColorCorrection color) =>
      '$name  ${_signed(color.midtones)} · ${_signed(color.vibrance)}%';

  @override
  String rowLabel(String label) => label == 'Sans' ? 'None' : label;
  @override
  String missingRow(String label, String reason) =>
      '${rowLabel(label)}: upscale $reason';
  @override
  String get noUpscaleName => 'No upscale';
  @override
  String illustrationName(String label, int percent) =>
      '$label · illustration $percent%';
  @override
  String cardValues(ColorCorrection c) =>
      'Midtones ${_signed(c.midtones)} · Vibrance ${_signed(c.vibrance)}%';

  @override
  String smallFooter(String paper, String model) =>
      '$paper · print at 100%, no scaling · upscale $model · '
      'laminate before comparing: lamination darkens the midtones.';

  @override
  String largeHeader(String title) =>
      'proxyforge — Color sheet · $title · rows: midtones · '
      'columns: vibrance';
  @override
  String vibranceColumn(int v) => 'Vibrance ${_signed(v)}%';
  @override
  String get stripTitle => 'Gray (% ink) · pure CMYK · RGB';
  @override
  List<String> get swatchLetters => const ['C', 'M', 'Y', 'K', 'R', 'G', 'B'];
  @override
  String get footerNoUpscale => 'no upscale';
  @override
  String footerUpscale(String label, String model) => 'upscale $label $model';
  @override
  String largeFooter(String paper, String upscale) =>
      '$paper · print at 100%, no scaling · $upscale · '
      'laminate before comparing: lamination darkens the midtones.';

  @override
  String get upscaleDisabled => 'turned off';
  @override
  String get upscaleUnavailable => 'unavailable';
  @override
  String get upscaleFailed => 'failed';
}
