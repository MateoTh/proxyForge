import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ModifiedDot, ThumbnailImage;
import '../../widgets/skeleton.dart';
import '../mobile_keys.dart';

/// Tuile de la grille mobile (maquette rangée 2) : image 63:88 radius 10,
/// anneau `hl` (ouverte : 2 `bg` + 4 `pr`), badge `×N` haut-droite, coche
/// « modifiée » haut-gauche, nom 13/500, code mono 12 + point `pr`.
class MobileCardTile extends StatelessWidget {
  const MobileCardTile({
    super.key,
    required this.card,
    required this.thumbnailImage,
    required this.open,
    this.onTap,
  });

  final PreviewCard card;
  final ThumbnailImage thumbnailImage;
  final bool open;

  /// `null` : pas d'autres impressions connues, tuile inerte.
  final VoidCallback? onTap;

  /// Hauteur du texte sous l'image : nom 13 × 1.4 + 6 − 3 + code 12 × 1.4,
  /// arrondie au-dessus (les polices de repli sont plus hautes qu'Inter).
  static const double captionHeight = 48;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              // CSS : `0 0 0 2px bg, 0 0 0 4px pr` — la première ombre est
              // au-dessus ; Flutter peint dans l'ordre de la liste.
              boxShadow: open
                  ? [
                      BoxShadow(color: c.pr, spreadRadius: 4),
                      BoxShadow(color: c.bg, spreadRadius: 2),
                    ]
                  : [BoxShadow(color: c.hl, spreadRadius: 1)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 63 / 88,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: c.hl),
                    if (card.thumbnailUrl case final url?)
                      Image(
                        image: thumbnailImage(url),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: 0)
                            : child,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    if (card.qty > 1)
                      Positioned(top: 8, right: 8, child: _QtyBadge(card.qty)),
                    if (card.modified)
                      const Positioned(
                        top: 8,
                        left: 8,
                        child: CheckBadge(key: MobileKeys.modifiedBadge),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            card.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
          ),
          Transform.translate(
            offset: const Offset(0, -3),
            child: Row(
              spacing: 6,
              children: [
                Text(card.code, style: ForgeText.mono(12, color: c.fg3)),
                if (card.modified) const ModifiedDot(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyBadge extends StatelessWidget {
  const _QtyBadge(this.qty);

  final int qty;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '×$qty',
        style: ForgeText.mono(12, color: c.fg1, weight: FontWeight.w500),
      ),
    );
  }
}

/// Coche 24 × 24 radius 7 `pr` : carte modifiée (grille) ou impression
/// courante (feuille).
class CheckBadge extends StatelessWidget {
  const CheckBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.pr,
        borderRadius: BorderRadius.circular(7),
      ),
      child: const Icon(ForgeIcons.check, size: 14, color: Colors.white),
    );
  }
}
