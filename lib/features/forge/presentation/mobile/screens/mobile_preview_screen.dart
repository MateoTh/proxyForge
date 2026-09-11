import 'package:flutter/material.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/printing.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/skeleton.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_card_tile.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/printings_sheet.dart';

/// Aperçu mobile (maquette rangées 2 et 3) : en-tête retour + titre +
/// sous-titre, grille 2 colonnes, pied « Forger N cartes » + aide ; la
/// feuille des impressions se superpose quand une carte est ouverte.
class MobilePreviewScreen extends StatelessWidget {
  const MobilePreviewScreen({
    super.key,
    required this.state,
    required this.thumbnailImage,
    required this.onBack,
    required this.onOpen,
    required this.onForge,
    required this.onCloseCard,
    required this.onSelect,
    required this.onRetry,
  });

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onBack;
  final void Function(CardKey key) onOpen;
  final VoidCallback onForge;
  final VoidCallback onCloseCard;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  static const double columnGap = 12;
  static const double rowGap = 16;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final preview = state.preview!;
    final unique = preview.loading
        ? preview.skeletonCount
        : preview.cards.length;
    return Stack(
      children: [
        Column(
          children: [
            _Header(
              subtitle: previewSubtitle(unique, preview.summary.cardCount),
              onBack: onBack,
            ),
            Expanded(child: _grid(preview)),
            MobileFooter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  MobilePrimaryButton(
                    key: MobileKeys.previewForgeButton,
                    label: forgeCountLabel(preview.summary.cardCount),
                    icon: ForgeIcons.hammer,
                    onPressed: state.canForge ? onForge : null,
                  ),
                  Text(
                    previewHint(preview.modifiedCount),
                    textAlign: TextAlign.center,
                    style: ForgeText.ui(12.5, color: c.fg3),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (preview.open != null) ...[
          Positioned.fill(
            child: GestureDetector(
              key: MobileKeys.sheetScrim,
              behavior: HitTestBehavior.opaque,
              onTap: onCloseCard,
              child: ColoredBox(color: c.scrim),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PrintingsSheet(
              preview: preview,
              thumbnailImage: thumbnailImage,
              onClose: onCloseCard,
              onSelect: onSelect,
              onRetry: onRetry,
            ),
          ),
        ],
      ],
    );
  }

  Widget _grid(PreviewState preview) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 32;
        final tileWidth = (width - columnGap) / 2;
        final count = preview.loading
            ? preview.skeletonCount
            : preview.cards.length;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: rowGap,
            crossAxisSpacing: columnGap,
            mainAxisExtent: tileWidth * 88 / 63 + MobileCardTile.captionHeight,
          ),
          itemCount: count,
          itemBuilder: (context, i) {
            if (preview.loading) return const SkeletonTile.grid();
            final card = preview.cards[i];
            return MobileCardTile(
              key: MobileKeys.cardTile(card.key),
              card: card,
              thumbnailImage: thumbnailImage,
              open: preview.open == card.key,
              onTap: card.oracleId == null ? null : () => onOpen(card.key),
            );
          },
        );
      },
    );
  }
}

/// Barre 52 : chevron retour 44 × 44 `prt`, titre 17/600 + sous-titre 12.
class _Header extends StatelessWidget {
  const _Header({required this.subtitle, required this.onBack});

  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          spacing: 4,
          children: [
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: MobileKeys.backButton,
                onPressed: onBack,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(Icons.chevron_left, size: 26, color: c.prt),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    previewTitle,
                    style: ForgeText.ui(
                      17,
                      color: c.fg1,
                      weight: FontWeight.w600,
                      height: 1.2,
                    ).copyWith(letterSpacing: -0.02 * 17),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(12, color: c.fg3, height: 1.2),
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
