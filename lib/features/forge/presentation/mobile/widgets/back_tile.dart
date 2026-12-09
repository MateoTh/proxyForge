import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_radius.dart';
import '../../theme/forge_text.dart';
import '../../widgets/skeleton.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Tuile « Image du dos » (maquette Réglages · Deck) : 74 × 103, rayon
/// `ForgeRadius.card` ; choisie (FT-091) : filet `fg1` 2 px et coche ; sinon
/// bordure 1 `bd` ; légende 11 `fg3`.
class BackTile extends StatelessWidget {
  const BackTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.asset,
    this.fill,
    this.icon,
  });

  final String label;
  final bool selected;

  /// `null` : inerte (recto-verso désactivé).
  final VoidCallback? onTap;

  /// Image du dos intégré ; sinon [fill] + [icon].
  final String? asset;
  final Color? fill;
  final IconData? icon;

  static const double width = 74;
  static const double height = 103;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final asset = this.asset;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(
          spacing: 6,
          children: [
            Container(
              width: width,
              height: height,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: fill ?? c.sf2,
                borderRadius: BorderRadius.circular(ForgeRadius.card),
                border: selected ? null : Border.all(color: c.bd),
              ),
              // FT-091 : l'anneau du dos choisi devient un filet `fg1` 2 px
              // au premier plan (l'image n'est pas décalée).
              foregroundDecoration: selected
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(ForgeRadius.card),
                      border: Border.all(color: c.fg1, width: 2),
                    )
                  : null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (asset != null)
                    Image.asset(
                      asset,
                      fit: BoxFit.cover,
                      frameBuilder: (context, child, frame, wasSync) =>
                          frame == null && !wasSync
                          ? const SkeletonBox(radius: ForgeRadius.none)
                          : child,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  else if (icon != null)
                    Center(
                      child: Icon(
                        icon,
                        size: 22,
                        color: c.paper.withValues(alpha: .7),
                      ),
                    ),
                  if (selected)
                    const Positioned(top: 6, left: 6, child: CheckBadge()),
                ],
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(11, color: c.fg3),
            ),
          ],
        ),
      ),
    );
  }
}
