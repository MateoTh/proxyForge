import 'color_correction.dart';

/// FT-130 (Q1) : textes imprimés sur la planche couleur et la planche de
/// calibrage — des consignes que l'utilisateur lit pour imprimer. Ils
/// suivent la langue de l'app : le planificateur les reçoit au lieu de les
/// écrire en dur (français : `SheetTextsFr`, anglais : `SheetTextsEn`, dans
/// `lib/l10n`).
abstract interface class SheetTexts {
  /// Libellé des pages verso.
  String get backLabel;

  /// Repères Silhouette : nom du gabarit, puis la feuille ([what]) et la
  /// moitié haute ou basse ([half], vide sur une feuille entière).
  String silhouetteTemplate(String template, String what, String half);

  /// FT-137 (P1) : planche d'une perso Silhouette, nommée par sa disposition.
  String silhouetteCutFile(String name, String what, String half);
  String silhouetteSheet(int number);
  String get silhouetteCalibration;
  String get halfTop;
  String get halfBottom;

  /// Planche couleur des petits papiers.
  String colorSheetHeader(String title);
  String get columnNeutral;
  String get columnBright;
  String get columnVivid;
  String get columnCurrent;
  String columnHeader(String name, ColorCorrection color);

  /// Ligne sans upscale (le libellé interne de la ligne est `Sans`).
  String rowLabel(String label);
  String missingRow(String label, String reason);
  String get noUpscaleName;
  String illustrationName(String label, int percent);
  String cardValues(ColorCorrection color);
  String smallFooter(String paper, String model);

  /// Planche couleur des grands papiers.
  String largeHeader(String title);
  String vibranceColumn(int vibrance);
  String get stripTitle;

  /// Lettres des pastilles : cyan, magenta, jaune, noir, rouge, vert, bleu.
  List<String> get swatchLetters;
  String get footerNoUpscale;
  String footerUpscale(String label, String model);
  String largeFooter(String paper, String upscale);

  /// Raisons d'une ligne d'upscale absente.
  String get upscaleDisabled;
  String get upscaleUnavailable;
  String get upscaleFailed;
}
