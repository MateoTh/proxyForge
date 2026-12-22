// FT-130 (Q1) : le français des planches, déplacé tel quel depuis
// features/forge/domain/print_planner.dart et du cubit (I1).
import '../../features/forge/domain/color_correction.dart';
import '../../features/forge/domain/sheet_texts.dart';

class SheetTextsFr implements SheetTexts {
  const SheetTextsFr();

  @override
  String get backLabel => 'Verso';

  @override
  String silhouetteTemplate(String template, String what, String half) =>
      'Gabarit Silhouette $template · $what$half';
  @override
  String silhouetteCutFile(String name, String what, String half) =>
      'Fichier de coupe « $name » · $what$half';
  @override
  String silhouetteSheet(int number) => 'feuille $number';
  @override
  String get silhouetteCalibration => 'calibrage';
  @override
  String get halfTop => ' haut';
  @override
  String get halfBottom => ' bas';

  @override
  String colorSheetHeader(String title) =>
      'proxyforge — Planche couleur · $title';
  @override
  String get columnNeutral => 'Neutre';
  @override
  String get columnBright => 'Lumineux';
  @override
  String get columnVivid => 'Vif';
  @override
  String get columnCurrent => 'Actuel';
  @override
  String columnHeader(String name, ColorCorrection color) =>
      '$name  ${color.summary}';

  @override
  String rowLabel(String label) => label;
  @override
  String missingRow(String label, String reason) => '$label : upscale $reason';
  @override
  String get noUpscaleName => 'Sans upscale';
  @override
  String illustrationName(String label, int percent) =>
      '$label · illustration $percent %';
  @override
  String cardValues(ColorCorrection c) {
    String signed(int v) => v == 0 ? '0' : '+$v';
    return 'Tons ${signed(c.midtones)} · Vibrance ${signed(c.vibrance)} %';
  }

  @override
  String smallFooter(String paper, String model) =>
      '$paper · imprimer à 100 %, sans mise à l’échelle · '
      'upscale $model · plastifiez avant de comparer : la '
      'plastification assombrit les tons moyens.';

  @override
  String largeHeader(String title) =>
      'proxyforge — Planche couleur · $title · lignes : tons moyens · '
      'colonnes : vibrance';
  @override
  String vibranceColumn(int v) => 'Vibrance ${v == 0 ? '0' : '+$v'} %';
  @override
  String get stripTitle => 'Gris (% d’encre) · CMJN purs · RVB';
  @override
  List<String> get swatchLetters => const ['C', 'M', 'J', 'N', 'R', 'V', 'B'];
  @override
  String get footerNoUpscale => 'sans upscale';
  @override
  String footerUpscale(String label, String model) => 'upscale $label $model';
  @override
  String largeFooter(String paper, String upscale) =>
      '$paper · imprimer à 100 %, sans mise à l’échelle · '
      '$upscale · plastifiez avant de comparer : la plastification '
      'assombrit les tons moyens.';

  @override
  String get upscaleDisabled => 'désactivé';
  @override
  String get upscaleUnavailable => 'indisponible';
  @override
  String get upscaleFailed => 'impossible';
}
