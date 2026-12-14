import 'package:flutter/material.dart';

import '../motion/press_motion.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';

/// Bouton principal (FT-091, l'action principale de l'écran, seule à porter
/// l'orange) : fond `pr`, texte `onAccent` 13/700, rayon 0 ; désactivé :
/// fond `sf2`, texte `fg3`, opacité 0,6 (`.dis` de la maquette).
///
/// [ForgePrimaryButton.screen] (FT-092, charte K) : l'action d'écran, haute
/// de 40, marges 20, texte 14/700 ; désactivée sans opacité.
class ForgePrimaryButton extends StatelessWidget {
  const ForgePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 36,
    this.horizontalPadding = 18,
  }) : _screen = false;

  const ForgePrimaryButton.screen({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : height = 40,
       horizontalPadding = 20,
       _screen = true;

  /// FT-105 : contrôle de 32 de la charte (carte decklist web), marges 14.
  const ForgePrimaryButton.flat({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : height = 32,
       horizontalPadding = 14,
       _screen = true;

  final bool _screen;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    // FT-128 (MA12) : s'enfonce à l'appui ; en moins de mouvement, le fond
    // s'éclaircit le temps de l'appui.
    final button = PressMotion(enabled: onPressed != null, builder: _button);
    if (_screen) return button;
    return Opacity(opacity: onPressed == null ? .6 : 1, child: button);
  }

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
        ForgeText.ui(
          _screen ? ForgeSize.body : 13,
          color: c.onAccent,
          weight: FontWeight.w700,
        ),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(const RoundedRectangleBorder()),
      iconSize: WidgetStateProperty.all(16),
      elevation: WidgetStateProperty.all(0),
      tapTargetSize: _screen ? MaterialTapTargetSize.shrinkWrap : null,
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

/// Bouton destructif (FT-091) : fond `er`, texte `onError` 13/700, rayon 0.
class ForgeDestructiveButton extends StatelessWidget {
  const ForgeDestructiveButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return FilledButton(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all(c.er),
        foregroundColor: WidgetStateProperty.all(c.onError),
        overlayColor: WidgetStateProperty.all(c.onError.withValues(alpha: .08)),
        textStyle: WidgetStateProperty.all(
          ForgeText.ui(13, color: c.onError, weight: FontWeight.w700),
        ),
        shape: WidgetStateProperty.all(const RoundedRectangleBorder()),
        elevation: WidgetStateProperty.all(0),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// Bouton secondaire : filet `bd`, fond `sf`, texte `fg1` 13/700, rayon 0 ;
/// `active` (panneau Réglages ouvert, FT-091 : un élément choisi, à l'encre) :
/// filet `fg1` de 2 px, icône `fg1`.
///
/// Variantes de la charte (FT-092, K), sur fond transparent, texte et icône
/// `fg1` 14/700, filet `bd` ; désactivées : fond `sf2`, texte `fg3`, sans
/// filet. [ForgeSecondaryButton.flat] : contrôle de 32 ;
/// [ForgeSecondaryButton.screen] : action d'écran de 40, marges 20.
class ForgeSecondaryButton extends StatelessWidget {
  const ForgeSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 32,
    this.horizontalPadding = 12,
    this.active = false,
  }) : _charter = false;

  const ForgeSecondaryButton.flat({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.active = false,
  }) : height = 32,
       horizontalPadding = 12,
       _charter = true;

  /// FT-098 : bouton de barre de 28, marges 10 (« Mes designs », A1).
  const ForgeSecondaryButton.bar({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : height = 28,
       horizontalPadding = 10,
       active = false,
       _charter = true;

  const ForgeSecondaryButton.screen({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : height = 40,
       horizontalPadding = 20,
       active = false,
       _charter = true;

  final bool _charter;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final fg = c.fg1;
    final side = active
        ? BorderSide(color: c.fg1, width: 2)
        : BorderSide(color: c.bd);
    if (_charter) return _charterButton(c, side);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(c.sf),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : fg,
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.disabled) ? c.fg4 : (active ? c.fg1 : c.fg3),
      ),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .5)),
      side: WidgetStateProperty.all(side),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(13, color: fg, weight: FontWeight.w700),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(RoundedRectangleBorder(side: side)),
      iconSize: WidgetStateProperty.all(16),
    );
    final icon = this.icon;
    if (icon == null) {
      return OutlinedButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return OutlinedButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }

  Widget _charterButton(ForgeColors c, BorderSide side) {
    bool off(Set<WidgetState> s) => s.contains(WidgetState.disabled);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => off(s) ? c.sf2 : Colors.transparent,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => off(s) ? c.fg3 : c.fg1,
      ),
      iconColor: WidgetStateProperty.resolveWith((s) => off(s) ? c.fg3 : c.fg1),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .5)),
      side: WidgetStateProperty.resolveWith(
        (s) => off(s) ? BorderSide.none : side,
      ),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(ForgeSize.body, color: c.fg1, weight: FontWeight.w700),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(const RoundedRectangleBorder()),
      iconSize: WidgetStateProperty.all(16),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final icon = this.icon;
    if (icon == null) {
      return OutlinedButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return OutlinedButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

/// FT-089 : bouton tonal (« Essayer avec un exemple ») : FT-091, ce n'est pas
/// l'action principale, il passe à l'encre : fond `sf2`, texte et icône `fg1`
/// 13/700, rayon 0, sans bordure (filet `fg1` au survol) ; désactivé : texte
/// `fg4`.
class ForgeTonalButton extends StatelessWidget {
  const ForgeTonalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 36,
    this.horizontalPadding = 16,
    this.radius = ForgeRadius.none,
    this.fontSize = 13,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;
  final double radius;
  final double fontSize;

  /// Pleine largeur (mobile).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(c.sf2),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : c.fg1,
      ),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .6)),
      side: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.hovered)
            ? BorderSide(color: c.fg1)
            : BorderSide.none,
      ),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(fontSize, color: c.fg1, weight: FontWeight.w700),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(
        Size(expand ? double.infinity : 0, height),
      ),
      fixedSize: WidgetStateProperty.all(
        expand ? Size(double.infinity, height) : Size.fromHeight(height),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      iconSize: WidgetStateProperty.all(16),
      elevation: WidgetStateProperty.all(0),
    );
    final icon = this.icon;
    final text = Text(label, overflow: TextOverflow.ellipsis);
    if (icon == null) {
      return TextButton(style: style, onPressed: onPressed, child: text);
    }
    return TextButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: text,
    );
  }
}

/// FT-089 : bouton fantôme (« Choisir un fichier… », « Effacer ») : fond
/// transparent, texte [color] (défaut `fg2`) 13/700, icône `fg3`, rayon 0.
class ForgeGhostButton extends StatelessWidget {
  const ForgeGhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.height = 32,
    this.horizontalPadding = 12,
    this.fontSize = 13,
    this.radius = ForgeRadius.none,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final double height;
  final double horizontalPadding;
  final double fontSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final fg = color ?? c.fg2;
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : fg,
      ),
      iconColor: WidgetStateProperty.all(color ?? c.fg3),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .6)),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(fontSize, color: fg, weight: FontWeight.w700),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      iconSize: WidgetStateProperty.all(16),
    );
    final icon = this.icon;
    final text = Text(label, overflow: TextOverflow.ellipsis);
    if (icon == null) {
      return TextButton(style: style, onPressed: onPressed, child: text);
    }
    return TextButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: text,
    );
  }
}
