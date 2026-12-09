import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/printing.dart';
import '../../cubit/forge_cubit.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_dialogs.dart' show DesignsDialog, NoticeBanner;
import '../../widgets/preview_grid.dart' show PreviewGrid;
import '../../widgets/skeleton.dart';
import '../../widgets/undo_banner.dart';
import '../../formats.dart' show designsTitle;
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_card_tile.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_design_sheets.dart';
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
    required this.onApplyCount,
    required this.onRegroup,
    required this.onUndo,
    required this.onDismissUndo,
  });

  final ForgeState state;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onBack;
  final void Function(CardKey key) onOpen;
  final VoidCallback onForge;
  final VoidCallback onCloseCard;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-065 : compteur, « Tout regrouper », message d'annulation.
  final ValueChanged<int> onApplyCount;
  final VoidCallback onRegroup;
  final VoidCallback onUndo;
  final VoidCallback onDismissUndo;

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
              subtitle: previewSubtitle(
                unique,
                preview.summary.cardCount,
                language: preview.preferredLanguage,
                progress: preview.languageProgress,
              ),
              onBack: onBack,
              designCount: preview.designs.designs.length,
              onDesigns: () => DesignsDialog.showSheet(context, thumbnailImage),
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
                    previewHint(
                      preview.modifiedCount,
                      fallbacks: preview.fallbackCount,
                    ),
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
              onApplyCount: onApplyCount,
              onRegroup: onRegroup,
              onImportDesign: () => _import(context, preview),
              onSelectDesign: context.read<ForgeCubit>().selectDesign,
              onRevert: context.read<ForgeCubit>().revertToScryfall,
              onLanguage: context.read<ForgeCubit>().setGroupLanguage,
              onRetryLanguages: context.read<ForgeCubit>().retryLanguages,
            ),
          ),
        ],
        if (preview.notice case final notice?)
          Positioned(
            left: 16,
            right: 16,
            bottom: preview.open != null ? 480 : 140,
            child: Center(
              child: NoticeBanner(
                notice: notice,
                onDismiss: context.read<ForgeCubit>().dismissNotice,
              ),
            ),
          ),
        // FT-077 : cadrage plein cadre.
        if (preview.crop case final crop?)
          Positioned.fill(
            child: MobileCropSheet(
              key: ValueKey(crop.sourcePath),
              session: crop,
              thumbnailImage: thumbnailImage,
              onChanged: context.read<ForgeCubit>().updateCrop,
              onConfirm: context.read<ForgeCubit>().confirmCrop,
              onCancel: context.read<ForgeCubit>().cancelCrop,
            ),
          ),
        if (preview.undo case final undo?)
          Positioned(
            left: 16,
            right: 16,
            // Au-dessus de la feuille si elle est ouverte, sinon du pied.
            bottom: preview.open != null ? 480 : 140,
            child: Center(
              child: UndoBanner(
                undo: undo,
                undoKey: MobileKeys.undoButton,
                onUndo: onUndo,
                onDismiss: onDismissUndo,
              ),
            ),
          ),
      ],
    );
  }

  /// Feuille « Importer » : Photothèque, fichier, ou Mes designs.
  Future<void> _import(BuildContext context, PreviewState preview) async {
    final cubit = context.read<ForgeCubit>();
    final source = await showImportSheet(context, preview.openCard?.name ?? '');
    if (!context.mounted) return;
    switch (source) {
      case ImportSource.photos:
        await cubit.pickDesignImage();
      case ImportSource.files:
        await cubit.pickDesignImage(fromFiles: true);
      case ImportSource.library:
        await DesignsDialog.showSheet(context, thumbnailImage);
      case null:
        break;
    }
  }

  Widget _grid(PreviewState preview) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 32;
        final tileWidth = (width - columnGap) / 2;
        final tileHeight = tileWidth * 88 / 63 + MobileCardTile.captionHeight;
        // FT-065 : deux colonnes ; une carte répartie prend la rangée entière
        // (la case voisine reste vide, maquette H2).
        final rows = <List<Widget>>[];
        void single(Widget w) {
          if (rows.isEmpty ||
              rows.last.length >= 2 ||
              rows.last.first is _Full) {
            rows.add([w]);
          } else {
            rows.last.add(w);
          }
        }

        if (preview.loading) {
          for (var i = 0; i < preview.skeletonCount; i++) {
            single(
              SizedBox(height: tileHeight, child: const SkeletonTile.grid()),
            );
          }
        } else {
          for (final item in PreviewGrid.items(preview.cards)) {
            final card = item.first;
            if (item.length > 1) {
              rows.add([
                _Full(
                  MobileCardGroupFrame(
                    groups: item,
                    thumbnailImage: thumbnailImage,
                    open: preview.open,
                    onOpen: onOpen,
                  ),
                ),
              ]);
              continue;
            }
            single(
              MobileCardTile(
                key: MobileKeys.cardTile(card.key),
                card: card,
                thumbnailImage: thumbnailImage,
                open: preview.open == card.key,
                designCount: preview.designCount(card),
                onTap: card.oracleId == null ? null : () => onOpen(card.key),
              ),
            );
          }
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: rowGap),
          itemBuilder: (context, i) {
            final row = rows[i];
            if (row.first is _Full) return row.first;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: columnGap,
              children: [
                SizedBox(width: tileWidth, child: row[0]),
                if (row.length > 1) SizedBox(width: tileWidth, child: row[1]),
              ],
            );
          },
        );
      },
    );
  }
}

/// Barre 52 : chevron retour 44 × 44 `prt`, titre 17/600 + sous-titre 12.
class _Header extends StatelessWidget {
  const _Header({
    required this.subtitle,
    required this.onBack,
    required this.designCount,
    required this.onDesigns,
  });

  final String subtitle;
  final VoidCallback onBack;

  /// FT-077 : bouton Mes designs de la barre.
  final int designCount;
  final VoidCallback onDesigns;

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
                  shape: const RoundedRectangleBorder(),
                ),
                icon: Icon(Icons.chevron_left, size: 26, color: c.fg1),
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
                      weight: FontWeight.w700,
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
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: MobileKeys.designsButton,
                tooltip: designsTitle,
                onPressed: onDesigns,
                padding: EdgeInsets.zero,
                icon: Badge(
                  isLabelVisible: designCount > 0,
                  label: Text('$designCount'),
                  // FT-091 : compteur à l'encre (pas d'orange).
                  backgroundColor: c.fg1,
                  textColor: c.bg,
                  child: Icon(ForgeIcons.images, size: 22, color: c.fg1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rangée entière de la grille mobile (carte répartie, FT-065).
class _Full extends StatelessWidget {
  const _Full(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
