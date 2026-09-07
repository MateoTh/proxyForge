import 'package:flutter/material.dart';

import 'forge_theme.dart';

/// Styles de la maquette. Corps 14 / 1.4, libellés 13, mono 12.5.
abstract final class ForgeText {
  static TextStyle ui(
    double size, {
    required Color color,
    FontWeight weight = FontWeight.w400,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: forgeFontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle mono(
    double size, {
    required Color color,
    FontWeight weight = FontWeight.w400,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: forgeMonoFamily,
    fontFamilyFallback: forgeMonoFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}
