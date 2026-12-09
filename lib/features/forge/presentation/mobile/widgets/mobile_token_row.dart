import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';

/// Compteur `−` · valeur · `+` (36 px, bordure `bd`, rayon 0, valeur mono
/// 14/500 `min-width 28` à chiffres tabulaires).
class TokenCounter extends StatelessWidget {
  const TokenCounter({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.minusKey,
    this.plusKey,
  });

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
      height: 36,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CounterButton(key: minusKey, icon: Icons.remove, onTap: onMinus),
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.symmetric(vertical: BorderSide(color: c.bd)),
            ),
            child: Text(
              '$value',
              style: ForgeText.mono(
                14,
                color: c.fg1,
                weight: FontWeight.w500,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          _CounterButton(key: plusKey, icon: Icons.add, onTap: onPlus),
        ],
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: 36,
        child: Center(
          child: Icon(icon, size: 16, color: onTap == null ? c.fg4 : c.fg3),
        ),
      ),
    );
  }
}
