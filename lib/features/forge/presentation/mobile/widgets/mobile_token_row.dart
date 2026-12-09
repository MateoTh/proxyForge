import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';

/// Compteur `−` · valeur · `+` (36 de haut, cases de 36 ; FT-104 : 44 dans
/// l'aperçu du ticket), filet `bd`, rayon 0, valeur mono `body` à chiffres
/// tabulaires.
class TokenCounter extends StatelessWidget {
  const TokenCounter({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.minusKey,
    this.plusKey,
    this.size = 36,
  });

  /// Hauteur et largeur des cases.
  final double size;

  final int value;

  /// `null` : inerte (quantité minimale).
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final Key? minusKey;
  final Key? plusKey;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: size,
      clipBehavior: Clip.antiAlias,
      // Filet posé par-dessus : les cases gardent toute la hauteur.
      decoration: BoxDecoration(color: c.sf),
      foregroundDecoration: BoxDecoration(border: Border.all(color: c.bd)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CounterButton(
            key: minusKey,
            icon: Icons.remove,
            onTap: onMinus,
            size: size,
          ),
          Container(
            constraints: BoxConstraints(minWidth: size),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.symmetric(vertical: BorderSide(color: c.bd)),
            ),
            child: Text(
              '$value',
              style: ForgeText.mono(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w500,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          _CounterButton(
            key: plusKey,
            icon: Icons.add,
            onTap: onPlus,
            size: size,
          ),
        ],
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.size,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Icon(icon, size: 16, color: onTap == null ? c.fg4 : c.fg1),
        ),
      ),
    );
  }
}
