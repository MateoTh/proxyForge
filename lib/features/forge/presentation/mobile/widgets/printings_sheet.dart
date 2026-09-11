import 'package:flutter/material.dart';

import '../../../domain/models/printing.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/skeleton.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';
import 'mobile_card_tile.dart' show CheckBadge;

/// Feuille des impressions (maquette rangée 3) : poignée, en-tête nom + méta
/// + croix, carrousel de variantes 124 × 173, bouton « Conserver / Utiliser
/// <code> » qui ferme. Le choix est immédiat (`selectVariant`, FT-009).
class PrintingsSheet extends StatelessWidget {
  const PrintingsSheet({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
  });

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// Hauteur du carrousel : `padding 6 + 16` + image 173 + code + artiste +
  /// étiquette (≈ 241, polices de repli comprises).
  static const double carouselHeight = 266;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final modified = card?.modified ?? false;
    final code = card?.code ?? '';
    return Container(
      key: MobileKeys.sheet,
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.bd,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 1,
                        children: [
                          Text(
                            card?.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(
                              17,
                              color: c.fg1,
                              weight: FontWeight.w600,
                            ).copyWith(letterSpacing: -0.01 * 17),
                          ),
                          Text(
                            sheetMeta(
                              preview.printings,
                              variants?.length ?? 0,
                              modified: modified,
                              code: code,
                            ),
                            style: ForgeText.ui(12.5, color: c.fg3),
                          ),
                        ],
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        key: MobileKeys.sheetClose,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(ForgeIcons.x, size: 22, color: c.fg3),
                        onPressed: onClose,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _body(context, variants),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: MobilePrimaryButton(
                key: MobileKeys.sheetButton,
                label: sheetButtonLabel(modified: modified, code: code),
                onPressed: onClose,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    const padding = EdgeInsets.fromLTRB(20, 6, 20, 16);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) =>
                const SkeletonTile.printing(width: 124, height: 173),
          ),
        );
      case PrintingsLoad.failed:
        return SizedBox(
          height: 120,
          child: Center(
            // `Wrap` : le message et le lien passent à la ligne plutôt que de
            // déborder sur un écran étroit.
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Icon(ForgeIcons.alert, size: 16, color: c.fg4),
                Text(
                  printingsFailedMeta,
                  style: ForgeText.ui(13, color: c.fg3),
                ),
                Text('·', style: ForgeText.ui(13, color: c.fg4)),
                GestureDetector(
                  key: MobileKeys.sheetRetry,
                  onTap: onRetry,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      retryLabel,
                      style: ForgeText.ui(13, color: c.prt).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: c.prt,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case PrintingsLoad.ready:
        return SizedBox(
          height: carouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: variants?.length ?? 0,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final v = variants![i];
              return MobileVariantTile(
                key: MobileKeys.variantTile(v.key),
                variant: v,
                thumbnailImage: thumbnailImage,
                onTap: () => onSelect(v),
              );
            },
          ),
        );
    }
  }
}

/// Variante d'impression (124 × 173) : anneau `pr` + coche si courante ; code
/// mono 12.5 + année mono 12 `fg4` ; artiste 12.5 `fg3` ; étiquette de cadre.
class MobileVariantTile extends StatelessWidget {
  const MobileVariantTile({
    super.key,
    required this.variant,
    required this.thumbnailImage,
    required this.onTap,
  });

  final ArtworkVariant variant;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final v = variant;
    final p = v.primary;
    final label = frameLabel(p);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 124,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Container(
              height: 173,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                boxShadow: v.isCurrent
                    ? [
                        BoxShadow(color: c.pr, spreadRadius: 4),
                        BoxShadow(color: c.sf, spreadRadius: 2),
                      ]
                    : [BoxShadow(color: c.hl, spreadRadius: 1)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: c.hl),
                    if (p.thumbnailUrl case final url?)
                      Image(
                        image: thumbnailImage(url),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: 0)
                            : child,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    if (v.isCurrent)
                      const Positioned(top: 8, left: 8, child: CheckBadge()),
                  ],
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    cardCode(v.set, v.number),
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(12.5, color: c.fg1),
                  ),
                ),
                Text(
                  '${p.releasedAt.year}',
                  style: ForgeText.mono(12, color: c.fg4),
                ),
              ],
            ),
            Transform.translate(
              offset: const Offset(0, -2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    p.artist ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                  if (label != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: c.prbg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          11,
                          color: c.prt,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
