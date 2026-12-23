import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;

import '../../../../../l10n/app_strings.dart';
import '../../cubit/forge_state.dart';
import '../../forge_keys.dart';
import '../../motion/category_motion.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_motion.dart';
import '../../theme/forge_text.dart';
import '../../widgets/band_tile_size.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/mpc_section.dart';
import '../../widgets/skeleton.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';

/// FT-138 (MP13 à MP15) : la section « MPC Autofill » de la feuille, sans ses
/// images ([mpcSheetGrid]) — titre, source et rappel, filtres qui défilent,
/// compte ; ou recherche, panne, rien à montrer.
class MpcSheetBody extends StatefulWidget {
  const MpcSheetBody({
    super.key,
    required this.preview,
    required this.actions,
    required this.fold,
    required this.head,
  });

  final PreviewState preview;
  final MpcActions actions;
  final CategoryFold fold;
  final Widget head;

  @override
  State<MpcSheetBody> createState() => _MpcSheetBodyState();
}

class _MpcSheetBodyState extends State<MpcSheetBody> {
  /// Ouverte d'un toucher : à montrer une fois dépliée.
  bool _revealing = false;

  @override
  void didUpdateWidget(MpcSheetBody old) {
    super.didUpdateWidget(old);
    final folded = widget.fold.folded;
    if (old.fold.folded != folded) _revealing = !folded;
    if (_revealing && !widget.fold.moving) {
      _revealing = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// Après une longue liste d'impressions, le titre est au bas de la
  /// feuille : la section s'ouvrirait hors de l'écran.
  void _reveal() {
    if (!mounted) return;
    final box = context.findRenderObject()!;
    final viewport = RenderAbstractViewport.of(box);
    final position = Scrollable.of(context).position;
    final end = viewport.getOffsetToReveal(box, 1).offset;
    if (end <= position.pixels) return;
    // Sa fin, ou son titre si elle est plus haute que la feuille.
    final target = math.min(end, viewport.getOffsetToReveal(box, 0).offset);
    if (ForgeMotion.reducedOf(context)) return position.jumpTo(target);
    position.animateTo(
      target,
      duration: ForgeMotion.categoryWidth,
      curve: ForgeMotion.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final fold = widget.fold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, thickness: 1, color: c.bd),
        const SizedBox(height: 4),
        widget.head,
        if (fold.showsOpen)
          CategoryFoldBody(
            key: MobileKeys.sheetCategoryBody(ArtCategory.mpc),
            fold: fold,
            fadeKey: MobileKeys.sheetCategoryTiles(ArtCategory.mpc),
            child: _content(context),
          ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    final preview = widget.preview;
    final section = preview.mpc!;
    final images = preview.mpcImages;
    final caption = ForgeText.ui(ForgeSize.caption, color: c.fg3);
    final ready = section.load == MpcLoad.ready;
    final twoFaces = mpcTwoFaces(preview);
    final message = MpcMessage.of(
      context,
      preview: preview,
      actions: widget.actions,
      button: MobileSecondaryButton.new,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${strings.mpcSource}. ${strings.mpcReminder}',
          style: caption.copyWith(height: 1.4),
        ),
        const SizedBox(height: 8),
        if (ready && (images.isNotEmpty || twoFaces))
          SizedBox(
            height: 36,
            child: MpcControls(
              section: section,
              images: images,
              shown: preview.mpcShown.length,
              twoFaces: twoFaces,
              actions: widget.actions,
              showsCount: false,
            ),
          ),
        if (ready && images.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              strings.mpcCount(
                preview.mpcShown.length,
                images.length,
                filtered: section.filters.isActive,
              ),
              style: caption,
            ),
          ),
        if (message != null)
          Padding(padding: const EdgeInsets.only(top: 4), child: message),
        if (!ready && message == null) ...[
          Text(
            strings.mpcSearching,
            style: ForgeText.ui(ForgeSize.body, color: c.fg2),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 2 * 12) / 3;
              return Row(
                spacing: 12,
                children: [
                  for (var i = 0; i < 3; i++)
                    SkeletonTile.printing(width: width, height: width * 1.4),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Les images, trois par rangée, construites à la demande : chaque vignette
/// vient de Google. « Afficher plus » prend la place suivante. `null` :
/// repliée, ou rien à montrer.
Widget? mpcSheetGrid({
  required PreviewState preview,
  required MpcActions actions,
  required ThumbnailImage thumbnailImage,
  required CategoryFold fold,
  required double gap,
}) {
  final section = preview.mpc!;
  if (section.load != MpcLoad.ready || !fold.showsList) return null;
  final shown = preview.mpcShown;
  if (shown.isEmpty) return null;
  final card = preview.openCard!;
  final page = shown.take(section.limit).toList();
  final more = shown.length > page.length;
  final cells = page.length + (more ? 1 : 0);
  Widget cell(BuildContext context, int i) {
    if (i == page.length) {
      return MpcMoreTile(
        count: AppStrings.of(context).mpcMoreCount(page.length, shown.length),
        onTap: actions.onMore,
      );
    }
    final image = page[i];
    return MpcTile(
      key: ForgeKeys.mpcTile(image.id),
      touch: true,
      image: image,
      thumbnailImage: thumbnailImage,
      selected: wearsMpc(card, section.face, image),
      onTap: () => actions.onApply(image),
      onApplyAll: () => actions.onApplyAll(image),
      onZoom: () => actions.onZoom(image),
      onRetry: () => actions.onRetryThumbnail(image.art.thumbnailUrl),
      canRetry: () => !actions.thumbnailsRefused(),
    );
  }

  return SliverOpacity(
    key: MobileKeys.sheetMpcFade,
    opacity: fold.tilesOpacity,
    sliver: SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.crossAxisExtent - 2 * gap) / 3;
          return BandTileSize(
            size: Size(width, width * 1.4),
            child: SliverList.builder(
              itemCount: (cells + 2) ~/ 3,
              itemBuilder: (context, r) => Padding(
                padding: EdgeInsets.only(top: r == 0 ? 0 : 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: gap,
                  children: [
                    for (var i = r * 3; i < cells && i < r * 3 + 3; i++)
                      SizedBox(width: width, child: cell(context, i)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
