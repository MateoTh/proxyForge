import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Couleur d'impression (FT-060) : les cartes sortent sombres et ternes, plus
/// encore sous plastification. On corrige dans le PDF, avant l'imprimante :
/// une courbe éclaircit les **tons moyens** (noir et blanc fixes), puis la
/// **vibrance** relève les couleurs ternes plus que les couleurs déjà vives.
/// Pur : la même correction sert au PDF, au fond perdu et aux vignettes.
///
/// FT-062 : la courbe s'applique à la **luminance**, par un facteur commun aux
/// trois canaux — appliquée canal par canal, elle resserrait leurs écarts et
/// délavait la couleur (Lumineux faisait −6 % de saturation).
class ColorCorrection extends Equatable {
  const ColorCorrection({this.midtones = 0, this.vibrance = 0});

  /// Identité : aucun pixel ne change.
  static const ColorCorrection neutral = ColorCorrection();

  static const int step = 5;
  static const int maxMidtones = 30;
  static const int maxVibrance = 80;

  /// Valeurs bornées et arrondies au pas des curseurs.
  factory ColorCorrection.clamped({
    required int midtones,
    required int vibrance,
  }) => ColorCorrection(
    midtones: _snap(midtones, maxMidtones),
    vibrance: _snap(vibrance, maxVibrance),
  );

  /// Tons moyens, 0 → 30 : γ = 100 / (100 + t).
  final int midtones;

  /// Vibrance en %, 0 → 80.
  final int vibrance;

  bool get isNeutral => midtones == 0 && vibrance == 0;

  /// `+15 · +10 %`, `0 · 0 %` en Neutre.
  String get summary => '${_signed(midtones)} · ${_signed(vibrance)} %';

  /// Courbe des tons moyens, une entrée par niveau 0–255 : c'est aussi
  /// l'effet exact sur un gris.
  List<int> get lut => List<int>.generate(
    256,
    (i) => _curve(_gamma, i.toDouble()).round(),
    growable: false,
  );

  /// γ = 100 / (100 + t).
  double get _gamma => 100 / (100 + midtones);

  /// Corrige en place un buffer RGB (`channels` = 3) ou RGBA (4, l'alpha
  /// n'est pas touché).
  void applyRgb(Uint8List data, {int channels = 3}) {
    if (isNeutral) return;
    final gamma = _gamma;
    final v = vibrance / 100;
    for (var i = 0; i + 2 < data.length; i += channels) {
      final (r, g, b) = _pixel(gamma, v, data[i], data[i + 1], data[i + 2]);
      data[i] = r;
      data[i + 1] = g;
      data[i + 2] = b;
    }
  }

  /// Corrige une couleur `0xRRGGBB` (fond perdu).
  int applyRgbInt(int rgb) {
    if (isNeutral) return rgb;
    final (r, g, b) = _pixel(
      _gamma,
      vibrance / 100,
      (rgb >> 16) & 0xFF,
      (rgb >> 8) & 0xFF,
      rgb & 0xFF,
    );
    return (r << 16) | (g << 8) | b;
  }

  static (int, int, int) _pixel(
    double gamma,
    double v,
    int r0,
    int g0,
    int b0,
  ) {
    var r = r0.toDouble();
    var g = g0.toDouble();
    var b = b0.toDouble();
    final l0 = _luma(r, g, b);
    if (l0 > 0) {
      // Facteur commun, plafonné pour qu'aucun canal ne sature : la teinte
      // d'un pixel clair et vif est conservée.
      final mx0 = math.max(r, math.max(g, b));
      final f = math.min(_curve(gamma, l0) / l0, 255 / mx0);
      r *= f;
      g *= f;
      b *= f;
    }
    final mx = math.max(r, math.max(g, b));
    if (mx == 0 || v == 0) return (_byte(r), _byte(g), _byte(b));
    final mn = math.min(r, math.min(g, b));
    final k = 1 + v * (1 - (mx - mn) / mx);
    final l = _luma(r, g, b);
    int c(double x) => _byte(l + (x - l) * k);
    return (c(r), c(g), c(b));
  }

  static double _luma(double r, double g, double b) =>
      0.2126 * r + 0.7152 * g + 0.0722 * b;

  /// Courbe en un point réel de luminance (la table [lut] en est l'arrondi).
  static double _curve(double gamma, double l) =>
      255 * math.pow(l / 255, gamma).toDouble();

  static int _byte(double x) => x.round().clamp(0, 255);

  static int _snap(int value, int max) =>
      ((value / step).round() * step).clamp(0, max);

  static String _signed(int value) => value == 0 ? '0' : '+$value';

  @override
  List<Object?> get props => [midtones, vibrance];
}

/// Préréglages du groupe Couleur (FT-060) ; `custom` lit les curseurs.
enum ColorPreset {
  neutral,
  bright,
  vivid,
  custom;

  /// Valeurs du préréglage ; `null` pour `custom`.
  ColorCorrection? get fixed => switch (this) {
    neutral => ColorCorrection.neutral,
    bright => const ColorCorrection(midtones: 15, vibrance: 15),
    vivid => const ColorCorrection(midtones: 15, vibrance: 40),
    custom => null,
  };
}
