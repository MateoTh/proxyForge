import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'forge_colors.dart';

/// Texte : Inter (asset). Mono : pile de repli de la maquette, polices
/// système — décision utilisateur 2026-09-07, pas de JetBrains Mono embarqué
/// sur desktop et mobile. EN-005 : un navigateur ne donne pas accès aux
/// polices système (Flutter irait chercher des polices chez Google) ; le web
/// prend JetBrains Mono (OFL, assets/fonts/OFL-JetBrainsMono.txt).
const String forgeFontFamily = 'Inter';
final String forgeMonoFamily = forgeMonoFamilyFor(isWeb: kIsWeb);
const List<String> forgeMonoFallback = ['Consolas', 'monospace'];

String forgeMonoFamilyFor({required bool isWeb}) =>
    isWeb ? 'JetBrains Mono' : 'Menlo';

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
