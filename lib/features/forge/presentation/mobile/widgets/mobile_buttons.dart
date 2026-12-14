import 'package:flutter/material.dart';

import '../../motion/press_motion.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_motion.dart';
import '../../theme/forge_radius.dart';
import '../../theme/forge_text.dart';

/// Bouton principal mobile (maquette rangée 10 ; FT-091 : seule action à
/// porter l'orange) : fond `pr`, texte `onAccent`, 48 px / rayon 0 / 16-700
/// par défaut ; variante 44 / 14 dans la carte d'erreur. Désactivé : fond
/// `sf2`, texte `fg3`, opacité 0,6.
class MobilePrimaryButton extends StatelessWidget {
  const MobilePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 48,
    this.radius = ForgeRadius.none,
    this.fontSize = 16,
    this.weight = FontWeight.w700,
    this.horizontalPadding = 16,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double radius;

  /// FT-102 : 22 dans le pied de l'Aperçu (MB5).
  final double horizontalPadding;
  final double fontSize;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? .6 : 1,
    // FT-128 (MA12) : s'enfonce à l'appui du doigt, comme au desktop ; en
    // moins de mouvement, le fond s'éclaircit le temps de l'appui.
    child: PressMotion(enabled: onPressed != null, builder: _button),
  );

  Widget _button(BuildContext context, double light) {
    final c = ForgeColors.of(context);
    final reduced = ForgeMotion.reducedOf(context);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? c.sf2
            : PressMotion.lighten(c.pr, c.paper, light),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg3 : c.onAccent,
      ),
      // FT-128 (MA12) : en moins de mouvement, l'éclaircissement est le seul
      // retour d'appui (le voile et l'encre l'assombriraient).
      overlayColor: WidgetStateProperty.resolveWith(
        (s) => reduced && s.contains(WidgetState.pressed)
            ? c.onAccent.withValues(alpha: 0)
            : c.onAccent.withValues(alpha: .08),
      ),
      splashFactory: reduced ? NoSplash.splashFactory : null,
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(fontSize, color: c.onAccent, weight: weight),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      iconSize: WidgetStateProperty.all(18),
      elevation: WidgetStateProperty.all(0),
    );
    final icon = this.icon;
    return icon == null
        ? FilledButton(style: style, onPressed: onPressed, child: Text(label))
        : FilledButton.icon(
            style: style,
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          );
  }
}

/// Bouton secondaire mobile : filet `bd`, fond `sf`, texte `fg1` 14/700,
/// 44 px / rayon 0 par défaut (40 px dans le bandeau de progression).
class MobileSecondaryButton extends StatelessWidget {
  const MobileSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 44,
    this.horizontalPadding = 14,
    this.radius = ForgeRadius.none,
    this.fontSize = 14,
    this.singleLine = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;

  /// FT-091 : 0 partout (contrôle).
  final double radius;

  /// FT-089 : 15 sur le pied de l'accueil web.
  final double fontSize;

  /// FT-089 : libellé sur une ligne (`nowrap` de la maquette), réduit au
  /// besoin — demi-pied de l'accueil web. Défaut : le libellé passe à la
  /// ligne, comme avant.
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(c.sf),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : c.fg1,
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : c.fg1,
      ),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .5)),
      side: WidgetStateProperty.all(BorderSide(color: c.bd)),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(fontSize, color: c.fg1, weight: FontWeight.w700),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      iconSize: WidgetStateProperty.all(18),
    );
    final icon = this.icon;
    final Widget text = singleLine
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, softWrap: false),
          )
        // FT-091 : Archivo 700 est plus large qu'Inter 500 ; un libellé qui
        // passe sur deux lignes reste centré dans le bouton.
        : Text(label, textAlign: TextAlign.center);
    if (icon == null) {
      return OutlinedButton(style: style, onPressed: onPressed, child: text);
    }
    return OutlinedButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: text,
    );
  }
}

/// Chip d'action (« Coller ») : 32 px, `padding 0 12`, rayon 0 ; FT-091, pas
/// l'action principale : fond `sf2`, texte / icône `fg1` 13/700, icône 14.
class MobileChipButton extends StatelessWidget {
  const MobileChipButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(c.sf2),
      foregroundColor: WidgetStateProperty.all(c.fg1),
      iconColor: WidgetStateProperty.all(c.fg1),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .6)),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(13, color: c.fg1, weight: FontWeight.w700),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12),
      ),
      minimumSize: WidgetStateProperty.all(const Size(0, 32)),
      fixedSize: WidgetStateProperty.all(const Size.fromHeight(32)),
      tapTargetSize: MaterialTapTargetSize.padded,
      shape: WidgetStateProperty.all(const RoundedRectangleBorder()),
      iconSize: WidgetStateProperty.all(14),
    );
    final icon = this.icon;
    if (icon == null) {
      return TextButton(style: style, onPressed: onPressed, child: Text(label));
    }
    return TextButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
