import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Bouton primaire de la maquette : fond `pr`, texte blanc 13/500, radius 8 ;
/// désactivé : fond `hl`, texte `fg4`.
class ForgePrimaryButton extends StatelessWidget {
  const ForgePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 36,
    this.horizontalPadding = 18,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.hl : c.pr,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : Colors.white,
      ),
      overlayColor: WidgetStateProperty.all(
        Colors.white.withValues(alpha: .08),
      ),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(13, color: Colors.white, weight: FontWeight.w500),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      iconSize: WidgetStateProperty.all(16),
      elevation: WidgetStateProperty.all(0),
    );
    final icon = this.icon;
    if (icon == null) {
      return FilledButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

/// Bouton secondaire : bordure `bd`, fond `sf`, texte `fg1` 13/500 ;
/// `active` (panneau Réglages ouvert) : fond `prbg`, texte / icône `prt`.
class ForgeSecondaryButton extends StatelessWidget {
  const ForgeSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 32,
    this.horizontalPadding = 12,
    this.active = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final fg = active ? c.prt : c.fg1;
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.all(active ? c.prbg : c.sf),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : fg,
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.disabled) ? c.fg4 : (active ? c.prt : c.fg3),
      ),
      overlayColor: WidgetStateProperty.all(c.hl.withValues(alpha: .5)),
      side: WidgetStateProperty.resolveWith(
        (s) =>
            BorderSide(color: s.contains(WidgetState.disabled) ? c.hl : c.bd),
      ),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(13, color: fg, weight: FontWeight.w500),
      ),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      minimumSize: WidgetStateProperty.all(Size(0, height)),
      fixedSize: WidgetStateProperty.all(Size.fromHeight(height)),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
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
}

/// FT-089 : bouton tonal (« Essayer avec un exemple ») : fond `prbg`, texte
/// et icône `prt` 13/500, radius 8, sans bordure ; désactivé : fond `hl`.
class ForgeTonalButton extends StatelessWidget {
  const ForgeTonalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 36,
    this.horizontalPadding = 16,
    this.radius = 8,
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
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.hl : c.prbg,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? c.fg4 : c.prt,
      ),
      overlayColor: WidgetStateProperty.all(c.pr.withValues(alpha: .08)),
      side: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.hovered)
            ? BorderSide(color: c.pr)
            : BorderSide.none,
      ),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(fontSize, color: c.prt, weight: FontWeight.w500),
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
/// transparent, texte [color] (défaut `fg2`) 13/500, icône `fg3`.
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
    this.radius = 8,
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
        ForgeText.ui(fontSize, color: fg, weight: FontWeight.w500),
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
