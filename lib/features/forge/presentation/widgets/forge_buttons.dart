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
