import 'package:flutter/material.dart';

import 'forge_colors.dart';

/// Texte : Inter (asset). Mono : pile de repli de la maquette, polices
/// système — décision utilisateur 2026-09-07, pas de JetBrains Mono embarqué.
const String forgeFontFamily = 'Inter';
const String forgeMonoFamily = 'Menlo';
const List<String> forgeMonoFallback = ['Consolas', 'monospace'];

ThemeData forgeTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? ForgeColors.dark
      : ForgeColors.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: forgeFontFamily,
    colorSchemeSeed: colors.pr,
  );
  return base.copyWith(
    scaffoldBackgroundColor: colors.bg,
    splashFactory: NoSplash.splashFactory,
    textTheme: base.textTheme.apply(
      bodyColor: colors.fg1,
      displayColor: colors.fg1,
    ),
    extensions: [colors],
  );
}
