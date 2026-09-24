import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Couleur d'impression (FT-060) : les cartes sortent sombres et ternes, plus
/// encore sous plastification. On corrige dans le PDF, avant l'imprimante :
/// une courbe éclaircit les **tons moyens** (noir et blanc fixes), puis la
/// **vibrance** relève les couleurs ternes plus que les couleurs déjà vives.
/// Pur : la même correction sert au PDF, au fond perdu et aux vignettes.
class ColorCorrection extends Equatable {
  const ColorCorrection({this.midtones = 0, this.vibrance = 0});

  /// Identité : aucun pixel ne change.
  static const ColorCorrection neutral = ColorCorrection();

  static const int step = 5;
  static const int maxMidtones = 30;
  static const int maxVibrance = 40;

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

  /// Vibrance en %, 0 → 40.
  final int vibrance;

  bool get isNeutral => midtones == 0 && vibrance == 0;

  /// `+15 · +10 %`, `0 · 0 %` en Neutre.
  String get summary => '${_signed(midtones)} · ${_signed(vibrance)} %';

  /// Courbe des tons moyens, une entrée par niveau 0–255.
  List<int> get lut {
    final gamma = 100 / (100 + midtones);
    return List<int>.generate(
      256,
      (i) => (255 * math.pow(i / 255, gamma)).round(),
      growable: false,
    );
  }

  /// Corrige en place un buffer RGB (`channels` = 3) ou RGBA (4, l'alpha
  /// n'est pas touché).
  void applyRgb(Uint8List data, {int channels = 3}) {
    if (isNeutral) return;
    final curve = lut;
    final v = vibrance / 100;
    for (var i = 0; i + 2 < data.length; i += channels) {
      final (r, g, b) = _pixel(curve, v, data[i], data[i + 1], data[i + 2]);
      data[i] = r;
      data[i + 1] = g;
      data[i + 2] = b;
    }
  }

  /// Corrige une couleur `0xRRGGBB` (fond perdu).
  int applyRgbInt(int rgb) {
    if (isNeutral) return rgb;
    final (r, g, b) = _pixel(
      lut,
      vibrance / 100,
      (rgb >> 16) & 0xFF,
      (rgb >> 8) & 0xFF,
      rgb & 0xFF,
    );
    return (r << 16) | (g << 8) | b;
  }

  static (int, int, int) _pixel(
    List<int> curve,
    double v,
    int r0,
    int g0,
    int b0,
  ) {
    final r = curve[r0];
    final g = curve[g0];
    final b = curve[b0];
    final mx = math.max(r, math.max(g, b));
    if (mx == 0 || v == 0) return (r, g, b);
    final mn = math.min(r, math.min(g, b));
    final k = 1 + v * (1 - (mx - mn) / mx);
    final l = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    int c(int x) => (l + (x - l) * k).round().clamp(0, 255);
    return (c(r), c(g), c(b));
  }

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
    bright => const ColorCorrection(midtones: 15, vibrance: 10),
    vivid => const ColorCorrection(midtones: 15, vibrance: 25),
    custom => null,
  };
}
