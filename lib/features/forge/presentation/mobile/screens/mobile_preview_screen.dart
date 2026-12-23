import '../../../../../l10n/app_strings.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/printing.dart';
import '../../cubit/forge_cubit.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_fan.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_dialogs.dart' show DesignsDialog, NoticeBanner;
import '../../widgets/preview_grid.dart' show PreviewGrid;
import '../../widgets/skeleton.dart';
import '../../widgets/undo_banner.dart';
import '../mobile_keys.dart';
import '../widgets/mobile_buttons.dart';
import '../widgets/mobile_card_tile.dart';
import '../widgets/back_picker_sheet.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/mobile_design_sheets.dart';
import '../widgets/mobile_token_section.dart';
import '../widgets/printings_sheet.dart';
import '../widgets/mpc_zoom_screen.dart';
import '../../widgets/mpc_section.dart' show MpcActions;
import '../../motion/phase_motion.dart';
import '../../motion/panel_presence.dart';
import '../../motion/toast_presence.dart';
import '../../theme/forge_motion.dart';
import '../../widgets/card_format_scope.dart';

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

  /// Message d'annulation (FT-065, FT-122).
  final VoidCallback onUndo;
  final VoidCallback onDismissUndo;

  static const double columnGap = 12;
  static const double rowGap = 14;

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
              // FT-134 (Q1) : « 22 cartes · 3 planches » dès que le plan
              // est calculé ; avant, le compte du chargement.
              subtitle: switch (preview.fill) {
                final fill? =>
                  AppStrings.of(context).mobilePreviewSheetSubtitle(
                    fill,
                    language: preview.preferredLanguage,
                    progress: preview.languageProgress,
                  ),
                null => AppStrings.of(context).mobilePreviewSubtitle(
                  unique,
                  preview.summary.cardCount,
                  language: preview.preferredLanguage,
                  progress: preview.languageProgress,
                  tokens: preview.tokens.where((t) => t.enabled).length,
                ),
              },
              onBack: onBack,
              designCount: preview.designs.designs.length,
              onDesigns: () => DesignsDialog.showSheet(context, thumbnailImage),
            ),
            // FT-128 (MA13) : le corps glisse, en-tête et pied restent.
            Expanded(child: PhaseSlide(child: _grid(preview))),
            // FT-102 (MB5) : aide et « Forger » sur une ligne.
            MobileFooter(
              child: Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Text(
                      // FT-134 (Q1) : « 5 emplacements libres ».
                      switch (preview.fill) {
                        final fill? =>
                          AppStrings.of(context).mobilePreviewFreeFooter(
                            fill.free,
                            fallbacks: preview.fallbackCount,
                          ),
                        null => AppStrings.of(context).mobilePreviewFooter(
                          preview.modifiedCount,
                          fallbacks: preview.fallbackCount,
                        ),
                      },
                      style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                    ),
                  ),
                  MobilePrimaryButton(
                    key: MobileKeys.previewForgeButton,
                    label: AppStrings.of(context).forgeLabel,
                    icon: ForgeIcons.hammer,
                    horizontalPadding: 22,
                    onPressed: state.canForge ? onForge : null,
                  ),
                ],
              ),
            ),
          ],
        ),
        // FT-103 : feuille du dos d'un jeton (recto-verso).
        if (preview.backPicker case final front?) ...[
          Positioned.fill(
            child: GestureDetector(
              key: MobileKeys.backSheetScrim,
              behavior: HitTestBehavior.opaque,
              onTap: context.read<ForgeCubit>().closeBackPicker,
              child: ColoredBox(color: c.scrim),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BackPickerSheet(
              preview: preview,
              front: front,
              onClose: context.read<ForgeCubit>().closeBackPicker,
              onSelect: (back) {
                final cubit = context.read<ForgeCubit>();
                cubit.setTokenBack(front, back);
                cubit.closeBackPicker();
              },
            ),
          ),
        ] else
          // FT-128 (MA2) : la feuille monte en 250 ms ; le voile ne bouge pas.
          Positioned.fill(
            child: PanelPresence(
              duration: ForgeMotion.sheet,
              lead: ForgeMotion.panelOutlineLead,
              scrim: GestureDetector(
                key: MobileKeys.sheetScrim,
                behavior: HitTestBehavior.opaque,
                onTap: onCloseCard,
                child: ColoredBox(color: c.scrim),
              ),
              panel: preview.open == null
                  ? null
                  : PrintingsSheet(
                      preview: preview,
                      thumbnailImage: thumbnailImage,
                      onClose: onCloseCard,
                      onSelect: onSelect,
                      onRetry: onRetry,
                      // FT-126 : exemplaire par exemplaire, comme sur desktop.
                      collapsed: state.collapsed,
                      onOpenCopy: context.read<ForgeCubit>().openCopy,
                      onStepCardCopies: context
                          .read<ForgeCubit>()
                          .stepCardCopies,
                      onRemoveCard: context.read<ForgeCubit>().removeCard,
                      twoSided: state.settings.print.twoSided,
                      onCardSides: context.read<ForgeCubit>().setCardSides,
                      onApplyAll: context.read<ForgeCubit>().applyToAllCopies,
                      onApplyArt: context.read<ForgeCubit>().applyArtToCopy,
                      onToggleCategory: context
                          .read<ForgeCubit>()
                          .toggleCategory,
                      onFullArtFilter: context
                          .read<ForgeCubit>()
                          .setFullArtFilter,
                      onSetFilter: context.read<ForgeCubit>().setSetFilter,
                      onArtistFilter: context
                          .read<ForgeCubit>()
                          .setArtistFilter,
                      onClearFilters: context.read<ForgeCubit>().clearFilters,
                      onImportDesign: () => _import(context, preview),
                      onSelectDesign: context.read<ForgeCubit>().selectDesign,
                      onRevert: context.read<ForgeCubit>().revertToScryfall,
                      onLanguage: context.read<ForgeCubit>().setGroupLanguage,
                      onRetryLanguages: context
                          .read<ForgeCubit>()
                          .retryLanguages,
                      mpc: _mpcActions(context.read<ForgeCubit>()),
                    ),
            ),
          ),
        if (preview.notice case final notice?)
          Positioned(
            left: 16,
            right: 16,
            bottom: _bannerBottom(preview),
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
        // FT-128 (MA8) : le bandeau monte et redescend.
        Positioned(
          left: 16,
          right: 16,
          // Au-dessus de la feuille si elle est ouverte, sinon du pied.
          bottom: _bannerBottom(preview),
          child: ToastPresence(
            toast: switch (preview.undo) {
              final undo? => Center(
                child: UndoBanner(
                  undo: undo,
                  undoKey: MobileKeys.undoButton,
                  onUndo: onUndo,
                  onDismiss: onDismissUndo,
                ),
              ),
              null => null,
            },
          ),
        ),
        // FT-138 : une image MPC en grand, par-dessus tout.
        if (preview.zoom?.mode == ZoomMode.mpc)
          if (preview.zoomMpc case final image?)
            Positioned.fill(
              child: MpcZoomScreen(
                preview: preview,
                image: image,
                thumbnailImage: thumbnailImage,
                onClose: context.read<ForgeCubit>().closeZoom,
                onStep: context.read<ForgeCubit>().zoomStep,
                onUse: context.read<ForgeCubit>().useZoomedPrinting,
              ),
            ),
      ],
    );
  }

  /// FT-126 : au-dessus du bouton « Appliquer aux N exemplaires » quand
  /// la feuille est ouverte (bas de la feuille s'il n'y en a pas), sinon
  /// au-dessus du pied.
  double _bannerBottom(PreviewState preview) {
    final card = preview.openCard;
    if (preview.open == null || card == null) return 140;
    final copies = preview.copyTotal(card.groupId);
    return (copies > 1 ? PrintingsSheet.applyBarHeight : 0) + 12;
  }

  static MpcActions _mpcActions(ForgeCubit cubit) => MpcActions(
    onToggle: cubit.toggleMpc,
    onRetry: cubit.retryMpc,
    onFace: cubit.setMpcFace,
    onFilters: cubit.setMpcFilters,
    onMore: cubit.showMoreMpc,
    onApply: cubit.applyMpc,
    onApplyAll: cubit.applyMpcToAll,
    onZoom: cubit.openZoomMpc,
    onRetryThumbnail: cubit.retryMpcThumbnail,
    thumbnailsRefused: () => cubit.mpcThumbnailsRefused,
  );

  /// Feuille « Importer » : Photothèque, fichier, ou Mes designs.
  Future<void> _import(BuildContext context, PreviewState preview) async {
    final cubit = context.read<ForgeCubit>();
    final card = preview.openCard;
    final source = await showImportSheet(
      context,
      card?.name ?? '',
      designCount: preview.designsFor(card?.identity).length,
    );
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
    final twoSided = state.settings.print.twoSided;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 32;
        final tileWidth = (width - columnGap) / 2;
        final tileHeight =
            tileWidth / CardFormatScope.of(context).aspectRatio +
            MobileCardTile.captionHeight;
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
          final cubit = context.read<ForgeCubit>();
          final rowWidth = width;
          for (final item in PreviewGrid.items(preview.cards)) {
            final card = item.first;
            final groupId = card.groupId;
            final slots = preview.slotsOf(groupId);
            // FT-126 (maquette JA) : un éventail sur sa rangée, étalé sur
            // toute la largeur ; une carte seule avant lui reste seule.
            if (slots.isNotEmpty) {
              final copies = [
                for (final a in slots) preview.groupForArt(groupId, a)!,
              ];
              final n = copies.length;
              final per =
                  (rowWidth - tileWidth) / (n - 1) >= PreviewGrid.fanMinStep
                  ? n
                  : math.max(
                      2,
                      ((rowWidth - tileWidth) / PreviewGrid.fanMinStep)
                              .floor() +
                          1,
                    );
              final ref = preview.openCopyRef;
              final undo = preview.undo;
              final flash =
                  undo != null &&
                      undo.kind == PreviewUndoKind.appliedToAll &&
                      ref?.groupId == groupId
                  ? undo
                  : null;
              final legend = PreviewGrid.legendOf(
                preview,
                groupId,
                twoSided: twoSided,
                strings: AppStrings.of(context),
              );
              for (var start = 0; start < n; start += per) {
                final count = math.min(per, n - start);
                final last = start + count == n;
                rows.add([
                  _Full(
                    CardFan(
                      key: ValueKey('fan-$groupId-$start'),
                      groupId: groupId,
                      name: card.name,
                      copies: copies.sublist(start, start + count),
                      start: start,
                      total: n,
                      tileWidth: tileWidth,
                      offset: count > 1
                          ? (rowWidth - tileWidth) / (count - 1)
                          : 0,
                      thumbnailImage: thumbnailImage,
                      legend: legend,
                      openIndex: ref?.groupId == groupId ? ref!.index : null,
                      modified: preview.cardModified(groupId),
                      badge: start == 0,
                      caption: last,
                      flashToken: flash,
                      // FT-128 (MA2) : le haut de la feuille du bas.
                      revealLimit: () => PrintingsSheet.top,
                      isFlipped: (i) =>
                          preview.isCopyFlipped(CopyRef(groupId, i)),
                      onOpen: card.identity == null
                          ? null
                          : (i) => cubit.openCopy(groupId, i),
                      onFlip: (i) => cubit.toggleCopyFace(CopyRef(groupId, i)),
                      designCount: preview.designCount(copies.first),
                      twoSided: twoSided,
                    ),
                  ),
                ]);
              }
              continue;
            }
            single(
              MobileCardTile(
                key: MobileKeys.cardTile(card.artKey),
                card: card,
                thumbnailImage: thumbnailImage,
                open: preview.open == card.key,
                designCount: preview.designCount(card),
                sidesMark: card.exceptionTo(twoSided),
                onTap: card.identity == null ? null : () => onOpen(card.key),
              ),
            );
          }
          // FT-103 (MB11) : les jetons du deck en fin de grille.
          if (preview.tokens.isNotEmpty || preview.tokensLoading) {
            rows.add([
              _Full(
                MobileTokenSection(
                  preview: preview,
                  thumbnailImage: thumbnailImage,
                  onMode: cubit.setTokenDuplex,
                  onCheckAll: cubit.setAllTokens,
                  onToggleTile: cubit.toggleTile,
                  onToggleToken: cubit.toggleToken,
                  onPairQty: cubit.setPairQty,
                  onBackAction: cubit.openBackPicker,
                  onOpen: onOpen,
                  onOpenCopy: cubit.openCopy,
                  onToggleGroup: cubit.setTokenGroupEnabled,
                  onStepGroup: cubit.stepTokenGroup,
                ),
              ),
            ]);
          }
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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

/// Barre (FT-102, MB5) : hauteur 56, filet bas `bd` ; chevron 44 `fg1`,
/// titre `title` gras + sous-titre `caption` `fg3`, Mes designs 44 `fg1`.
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
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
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
              children: [
                Text(
                  AppStrings.of(context).previewTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    ForgeSize.title,
                    color: c.fg1,
                    weight: FontWeight.w700,
                    height: 1.2,
                  ).copyWith(letterSpacing: -0.01 * ForgeSize.title),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    ForgeSize.caption,
                    color: c.fg3,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox.square(
            dimension: 44,
            child: IconButton(
              key: MobileKeys.designsButton,
              tooltip: AppStrings.of(context).designsTitle,
              onPressed: onDesigns,
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                shape: const RoundedRectangleBorder(),
              ),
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
