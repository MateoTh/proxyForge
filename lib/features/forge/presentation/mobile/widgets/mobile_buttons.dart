import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';

/// Bouton primaire mobile (maquette rangée 10) : fond `pr`, texte blanc,
/// 48 px / radius 12 / 16-600 par défaut ; variante 44 / radius 10 / 14-500
/// dans la carte d'erreur. Désactivé : fond `hl`, texte `fg4`.
class MobilePrimaryButton extends StatelessWidget {
  const MobilePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 48,
    this.radius = 12,
    this.fontSize = 16,
    this.weight = FontWeight.w600,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double radius;
  final double fontSize;
  final FontWeight weight;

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
        ForgeText.ui(fontSize, color: Colors.white, weight: weight),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16),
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

/// Bouton secondaire mobile : bordure `bd`, fond `sf`, texte `fg1` 14/500,
/// 44 px / radius 10 par défaut (40 px dans le bandeau de progression).
class MobileSecondaryButton extends StatelessWidget {
  const MobileSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 44,
    this.horizontalPadding = 14,
    this.radius = 10,
    this.fontSize = 14,
    this.singleLine = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double horizontalPadding;

  /// 10 (carte d'erreur, bandeau) ; 12 dans le pied de Terminé (maquette).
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
      side: WidgetStateProperty.resolveWith(
        (s) =>
            BorderSide(color: s.contains(WidgetState.disabled) ? c.hl : c.bd),
      ),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(fontSize, color: c.fg1, weight: FontWeight.w500),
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
        : Text(label);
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

/// Chip d'action (« Coller ») : 32 px, `padding 0 12`, radius 8, fond `prbg`,
/// texte / icône `prt` 13/500, icône 14.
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
      backgroundColor: WidgetStateProperty.all(c.prbg),
      foregroundColor: WidgetStateProperty.all(c.prt),
      iconColor: WidgetStateProperty.all(c.prt),
      overlayColor: WidgetStateProperty.all(c.pr.withValues(alpha: .12)),
      textStyle: WidgetStateProperty.all(
        ForgeText.ui(13, color: c.prt, weight: FontWeight.w500),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12),
      ),
      minimumSize: WidgetStateProperty.all(const Size(0, 32)),
      fixedSize: WidgetStateProperty.all(const Size.fromHeight(32)),
      tapTargetSize: MaterialTapTargetSize.padded,
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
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
