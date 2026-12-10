import 'package:flutter/material.dart';

import '../../domain/game/game_id.dart';
import 'forge_colors.dart';
import 'forge_radius.dart';
import 'forge_shadow.dart';

/// FT-091 : polices OFL embarquées sur toutes les plateformes, web compris
/// (aucune police système ni Google Fonts). Licences : `assets/fonts/OFL-*`.
const String forgeFontFamily = 'Archivo';
const String forgeMonoFamily = 'Martian Mono';
const String forgeDisplayFamily = 'Big Shoulders Display';

/// Thème Material entièrement explicite (FT-091) : pas de graine, dont les
/// tons ne sont pas maîtrisés ; l'orange ne sort que pour le bouton rempli
/// (action principale) et la progression.
///
/// FT-114 : l'accent est celui du jeu [game].
ThemeData forgeTheme(Brightness brightness, {GameId game = GameId.magic}) {
  final c = ForgeColors.forGame(brightness, game);
  const square = RoundedRectangleBorder();
  final shadow = ForgeShadow.of(brightness);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.pr,
    onPrimary: c.onAccent,
    secondary: c.fg1,
    onSecondary: c.bg,
    error: c.er,
    onError: c.onError,
    surface: c.sf,
    onSurface: c.fg1,
    onSurfaceVariant: c.fg3,
    outline: c.bd,
    outlineVariant: c.bd,
    surfaceTint: Colors.transparent,
    shadow: shadow.single.color,
    scrim: c.scrim,
    inverseSurface: c.tip,
    onInverseSurface: c.tipFg,
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: color, width: width),
      );
  final squareStyle = ButtonStyle(shape: WidgetStateProperty.all(square));
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: forgeFontFamily,
  );
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    splashFactory: NoSplash.splashFactory,
    textTheme: base.textTheme.apply(bodyColor: c.fg1, displayColor: c.fg1),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.fg1,
      selectionColor: c.fg1.withValues(alpha: .25),
      selectionHandleColor: c.fg1,
    ),
    // Une seule bordure, selon l'état : `bd` au repos, `fg1` 2 px au focus,
    // `er` en erreur. Pas d'`enabledBorder` / `focusedBorder` de thème : un
    // champ qui pose `border: InputBorder.none` (ou `collapsed`) n'en a
    // aucune, dans aucun état.
    inputDecorationTheme: InputDecorationTheme(
      border: WidgetStateInputBorder.resolveWith((s) {
        final focused = s.contains(WidgetState.focused);
        if (s.contains(WidgetState.error)) return field(c.er, focused ? 2 : 1);
        return focused ? field(c.fg1, 2) : field(c.bd);
      }),
    ),
    textButtonTheme: TextButtonThemeData(
      style: squareStyle.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.fg4 : c.fg1,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: squareStyle.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.sf2 : c.pr,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.fg3 : c.onAccent,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: squareStyle.copyWith(
        foregroundColor: WidgetStateProperty.all(c.fg1),
        side: WidgetStateProperty.all(BorderSide(color: c.bd)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: squareStyle),
    dialogTheme: DialogThemeData(
      shape: square,
      backgroundColor: c.sf,
      surfaceTintColor: Colors.transparent,
      shadowColor: shadow.single.color,
    ),
    popupMenuTheme: PopupMenuThemeData(
      shape: square,
      color: c.sf,
      surfaceTintColor: Colors.transparent,
      shadowColor: shadow.single.color,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.tip, boxShadow: shadow),
      textStyle: TextStyle(color: c.tipFg, fontFamily: forgeFontFamily),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      shape: square,
      backgroundColor: c.sf,
      modalBackgroundColor: c.sf,
      surfaceTintColor: Colors.transparent,
      shadowColor: shadow.single.color,
    ),
    snackBarTheme: SnackBarThemeData(
      shape: square,
      backgroundColor: c.tip,
      contentTextStyle: TextStyle(color: c.tipFg, fontFamily: forgeFontFamily),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.pr,
      linearTrackColor: c.sf2,
      circularTrackColor: Colors.transparent,
      borderRadius: BorderRadius.circular(ForgeRadius.none),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(c.fg3),
      radius: Radius.zero,
    ),
    extensions: [c],
  );
}
