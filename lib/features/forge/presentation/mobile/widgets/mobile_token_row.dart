import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../mobile_keys.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Ligne d'un jeton (maquette rangée 9) : case 24 × 24 (zone tactile 44),
/// nom 15/500, sous-ligne 12.5 `fg3`, compteur 36.
class MobileTokenRow extends StatelessWidget {
  const MobileTokenRow({
    super.key,
    required this.token,
    required this.subtitle,
    required this.onToggle,
    required this.onQty,
  });

  final PreviewToken token;
  final String subtitle;
  final VoidCallback onToggle;
  final ValueChanged<int> onQty;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final qty = token.card.qty;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        child: Row(
          spacing: 12,
          children: [
            // Zone tactile 44 autour de la case de 24 (maquette rangée 10).
            GestureDetector(
              key: MobileKeys.tokenCheck(token.key),
              behavior: HitTestBehavior.opaque,
              onTap: onToggle,
              child: SizedBox.square(
                dimension: 44,
                child: Center(
                  child: token.enabled
                      ? const CheckBadge()
                      : Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            border: Border.all(color: c.bd, width: 1.5),
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    token.card.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      15,
                      color: c.fg1,
                      weight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                ],
              ),
            ),
            TokenCounter(
              value: qty,
              minusKey: MobileKeys.tokenMinus(token.key),
              plusKey: MobileKeys.tokenPlus(token.key),
              onMinus: qty > 1 ? () => onQty(qty - 1) : null,
              onPlus: () => onQty(qty + 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compteur `−` · valeur · `+` (36 px, bordure `bd`, radius 10, valeur mono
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
        borderRadius: BorderRadius.circular(10),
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
