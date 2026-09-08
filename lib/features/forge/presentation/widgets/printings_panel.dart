import 'package:flutter/material.dart';

import '../../domain/models/printing.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'printing_tile.dart';
import 'skeleton.dart';

/// Panneau ancré au-dessus du pied (h 316) : en-tête nom + méta + `x`, bande
/// horizontale d'impressions, ou squelettes, ou « indisponibles ».
class PrintingsPanel extends StatelessWidget {
  const PrintingsPanel({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
  });

  static const double height = 316;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final meta = switch (preview.printings) {
      PrintingsLoad.loading => 'Chargement des impressions…',
      PrintingsLoad.ready => printingsMeta(variants?.length ?? 0),
      PrintingsLoad.failed || PrintingsLoad.idle => '',
    };
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.hl)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 28, right: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    card?.name ?? '',
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      16,
                      color: c.fg1,
                      weight: FontWeight.w600,
                    ).copyWith(letterSpacing: -.16),
                  ),
                ),
                Text(meta, style: ForgeText.ui(13, color: c.fg3)),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.printingsClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg3),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _body(context, variants)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return ListView(
          scrollDirection: Axis.horizontal,
          // 16 en haut, 8 en bas : le prototype rognait 6 px sous les tuiles.
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              const SkeletonTile.printing(),
            ],
          ],
        );
      case PrintingsLoad.failed:
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(ForgeIcons.alert, size: 16, color: c.fg4),
              Text(
                'Impressions indisponibles',
                style: ForgeText.ui(13, color: c.fg3),
              ),
              Text('·', style: ForgeText.ui(13, color: c.fg4)),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onRetry,
                  child: Text(
                    'Réessayer',
                    style: ForgeText.ui(13, color: c.prt).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.prt,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case PrintingsLoad.ready:
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
          itemCount: variants?.length ?? 0,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final v = variants![i];
            return PrintingTile(
              key: ValueKey('printing-${v.key.value}'),
              variant: v,
              thumbnailImage: thumbnailImage,
              onTap: () => onSelect(v),
            );
          },
        );
    }
  }
}
