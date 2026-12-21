import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'design_tiles.dart' show DashedBorder;
import 'horizontal_strip.dart';
import 'printings_panel.dart' show PrintingsPanel;
import 'skeleton.dart';

/// « Au dos de Treasure » (FT-024, FT-099 J5) : panneau de la hauteur du
/// panneau des impressions, filet haut `fg1` ; « Aucun » puis les jetons
/// possibles, 136 × 190, le dos choisi cerné de `fg1`.
class BackPickerPanel extends StatelessWidget {
  const BackPickerPanel({
    super.key,
    required this.preview,
    required this.front,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
  });

  // FT-123 : la hauteur d'avant, comme la bande d'un jeton (FT-125).
  static const double height = PrintingsPanel.tokenHeight;

  final PreviewState preview;
  final CardKey front;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(CardKey? back) onSelect;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.cardFor(front);
    final choices = preview.backChoices(front);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.fg1)),
      ),
      child: Column(
        children: [
          Container(
            height: 54,
            padding: const EdgeInsets.only(left: 28, right: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.bd)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    AppStrings.of(context).backPickerTitle(card?.name ?? ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      ForgeSize.title,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.backPickerClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: const RoundedRectangleBorder(),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg1),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: HorizontalStrip(
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
              itemCount: choices.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Align(
                    alignment: Alignment.topLeft,
                    child: _NoneTile(onTap: () => onSelect(null)),
                  );
                }
                final choice = choices[i - 1];
                return Align(
                  alignment: Alignment.topLeft,
                  child: _ChoiceTile(
                    key: ForgeKeys.backChoice(choice.token.key),
                    choice: choice,
                    thumbnailImage: thumbnailImage,
                    onTap: () => onSelect(choice.token.key),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// « Aucun » : tirets 1 `fg3`, libellé gras centré ; « simple face »
/// dessous.
class _NoneTile extends StatelessWidget {
  const _NoneTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: ForgeKeys.backPickerNone,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 136,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              CustomPaint(
                key: ForgeKeys.backNoneFrame,
                foregroundPainter: DashedBorder(color: c.fg3),
                child: SizedBox(
                  width: 136,
                  height: 190,
                  child: Center(
                    child: Text(
                      AppStrings.of(context).backPickerNoneLabel,
                      style: ForgeText.ui(
                        ForgeSize.body,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  AppStrings.of(context).backPickerNoneCaption,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un jeton possible au dos, comme une impression (FT-098) : l'image, filet
/// 2 `fg1` à 4 px si choisi ; dessous le nom mono, « Sélectionnée », le
/// code, et « au dos de … » s'il est déjà pris.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.choice,
    required this.thumbnailImage,
    required this.onTap,
  });

  final BackChoice choice;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = choice.token.card;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 136,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  if (choice.selected)
                    Positioned(
                      left: -4,
                      top: -4,
                      right: -4,
                      bottom: -4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: c.fg1, width: 2),
                          borderRadius: BorderRadius.circular(ForgeRadius.card),
                        ),
                      ),
                    ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(ForgeRadius.card),
                    child: SizedBox(
                      width: 136,
                      height: 190,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: c.sf2),
                          if (card.thumbnailUrl case final url?)
                            Image(
                              image: thumbnailImage(url),
                              fit: BoxFit.cover,
                              frameBuilder: (context, child, frame, wasSync) =>
                                  frame == null && !wasSync
                                  ? const SkeletonBox(radius: ForgeRadius.none)
                                  : child,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  card.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                ),
              ),
              if (choice.selected)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  color: c.fg1,
                  child: Text(
                    AppStrings.of(context).zoomSelectedLabel,
                    maxLines: 1,
                    style: ForgeText.ui(
                      ForgeSize.caption,
                      color: c.bg,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              Text(
                cardCode(card.set, card.number),
                maxLines: 1,
                style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
              ),
              if (choice.busyWith case final busy?)
                Text(
                  AppStrings.of(context).busyWithLabel(busy),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
