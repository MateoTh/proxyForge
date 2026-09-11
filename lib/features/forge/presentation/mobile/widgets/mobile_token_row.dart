import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ModifiedDot, ThumbnailImage;
import '../../widgets/skeleton.dart';
import '../mobile_keys.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Ligne d'un jeton (maquette rangée 9, refondue FT-049) : case 24 × 24
/// (zone tactile 44), vignette 40 × 56 + nom + sous-ligne (tap → feuille des
/// impressions), compteur 36 ; en recto-verso, un lien « Dos » sous la ligne.
class MobileTokenRow extends StatelessWidget {
  const MobileTokenRow({
    super.key,
    required this.token,
    required this.subtitle,
    required this.thumbnailImage,
    required this.onToggle,
    required this.onQty,
    required this.onStyle,
    this.backLabel,
    this.onBack,
  });

  final PreviewToken token;
  final String subtitle;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onToggle;
  final ValueChanged<int> onQty;

  /// Tap sur la vignette / le nom : changer le style (impression).
  final VoidCallback onStyle;

  /// Sous-ligne « Dos » ; `null` : absente (simple face ou jeton décoché).
  final String? backLabel;

  /// `null` : lien inerte (double face).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final qty = token.card.qty;
    final backLabel = this.backLabel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              spacing: 12,
              children: [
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
                  child: GestureDetector(
                    key: MobileKeys.tokenStyle(token.key),
                    behavior: HitTestBehavior.opaque,
                    onTap: onStyle,
                    child: Row(
                      spacing: 10,
                      children: [
                        _Thumb(token: token, thumbnailImage: thumbnailImage),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Row(
                                spacing: 6,
                                children: [
                                  Flexible(
                                    child: Text(
                                      token.card.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ForgeText.ui(
                                        15,
                                        color: c.fg1,
                                        weight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (token.card.modified) const ModifiedDot(),
                                ],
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
                      ],
                    ),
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
          if (backLabel != null)
            Padding(
              // Aligné sur la vignette (case 44 + gap 12).
              padding: const EdgeInsets.only(left: 56),
              child: GestureDetector(
                key: MobileKeys.tokenBack(token.key),
                behavior: HitTestBehavior.opaque,
                onTap: onBack,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    backLabel,
                    style: ForgeText.ui(
                      12.5,
                      color: onBack == null ? c.fg4 : c.prt,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Vignette 40 × 56 radius 6 (63:88), fond `hl`, squelette au chargement.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.token, required this.thumbnailImage});

  final PreviewToken token;
  final ThumbnailImage thumbnailImage;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final url = token.card.thumbnailUrl;
    return Container(
      width: 40,
      height: 56,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.hl,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.hl),
      ),
      child: url == null
          ? null
          : Image(
              image: thumbnailImage(url),
              fit: BoxFit.cover,
              frameBuilder: (context, child, frame, wasSync) =>
                  frame == null && !wasSync
                  ? const SkeletonBox(radius: 0)
                  : child,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
