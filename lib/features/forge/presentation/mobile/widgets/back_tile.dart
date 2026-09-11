import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../../widgets/skeleton.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Tuile « Image du dos » (maquette Réglages · Deck) : 74 × 103, radius 6 ;
/// sélectionnée : anneau 2 `bg` + 4 `pr` et coche ; sinon bordure 1 `bd` ;
/// légende 11 `fg3`.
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
                color: fill ?? c.hl,
                borderRadius: BorderRadius.circular(6),
                border: selected ? null : Border.all(color: c.bd),
                boxShadow: selected
                    ? [
                        BoxShadow(color: c.pr, spreadRadius: 4),
                        BoxShadow(color: c.bg, spreadRadius: 2),
                      ]
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (asset != null)
                    Image.asset(
                      asset,
                      fit: BoxFit.cover,
                      frameBuilder: (context, child, frame, wasSync) =>
                          frame == null && !wasSync
                          ? const SkeletonBox(radius: 0)
                          : child,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  else if (icon != null)
                    Center(
                      child: Icon(
                        icon,
                        size: 22,
                        color: Colors.white.withValues(alpha: .7),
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
