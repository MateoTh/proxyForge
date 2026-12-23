import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/models/card_face.dart';
import '../../../domain/mpc/mpc_image.dart';
import '../../cubit/forge_state.dart';
import '../../forge_keys.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/art_category.dart' show SelectedLabel;
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/card_zoom_view.dart' show ZoomImage;
import '../../widgets/forge_chip.dart';
import '../../widgets/mpc_section.dart' show mpcTwoFaces, wearsMpc;
import '../mobile_keys.dart';
import 'mobile_buttons.dart';

/// FT-138 (AC-26) : une image du catalogue en grand sur téléphone, en
/// vignette de 800 px ; ← → passent aux voisines, sans rien appliquer.
class MpcZoomScreen extends StatelessWidget {
  const MpcZoomScreen({
    super.key,
    required this.preview,
    required this.image,
    required this.thumbnailImage,
    required this.onClose,
    required this.onStep,
    required this.onUse,
  });

  final PreviewState preview;
  final MpcImage image;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final ValueChanged<int> onStep;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final strings = AppStrings.of(context);
    final card = preview.openCard!;
    final face = preview.mpc!.face;
    final stops = preview.zoomMpcImages;
    final index = stops.indexOf(image);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onClose();
      },
      // L'Aperçu et la feuille, dessous, se taisent.
      child: BlockSemantics(
        child: Material(
          key: MobileKeys.mpcZoom,
          color: c.bg,
          child: SafeArea(
            minimum: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      mpcTwoFaces(preview)
                          ? card.mpcNames[face == FaceSide.back ? 1 : 0]
                          : card.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(
                        ForgeSize.title,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        Flexible(
                          child: Text(
                            image.art.legend,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.mono(
                              ForgeSize.caption,
                              color: c.fg1,
                            ),
                          ),
                        ),
                        if (image.isCustomArt)
                          ForgeChip(strings.mpcAlteredChip),
                      ],
                    ),
                    Text(
                      strings.mpcZoomResolution(image.dpi),
                      style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                    ),
                  ],
                ),
                Expanded(
                  child: FittedBox(
                    child: ZoomImage(
                      key: ValueKey(image.id),
                      image: image.art.largeUrl,
                      thumbnail: image.art.thumbnailUrl,
                      thumbnailImage: thumbnailImage,
                      lowRes: null,
                      onDecoded: (_, _) {},
                    ),
                  ),
                ),
                Row(
                  children: [
                    _Step(
                      key: ForgeKeys.zoomPrev,
                      icon: ForgeIcons.chevLeft,
                      label: strings.mpcZoomPrevLabel,
                      onTap: index > 0 ? () => onStep(-1) : null,
                    ),
                    Expanded(
                      child: Text(
                        strings.mpcZoomCount(index + 1, stops.length),
                        textAlign: TextAlign.center,
                        style: ForgeText.ui(ForgeSize.body, color: c.fg2),
                      ),
                    ),
                    _Step(
                      key: ForgeKeys.zoomNext,
                      icon: ForgeIcons.chevRight,
                      label: strings.mpcZoomNextLabel,
                      onTap: index < stops.length - 1 ? () => onStep(1) : null,
                    ),
                  ],
                ),
                if (wearsMpc(card, face, image))
                  const SizedBox(
                    height: 48,
                    child: Center(child: SelectedLabel()),
                  )
                else
                  MobilePrimaryButton(
                    label: strings.mpcZoomUseLabel,
                    onPressed: onUse,
                  ),
                MobileSecondaryButton(
                  label: strings.mpcZoomReturnLabel,
                  height: 48,
                  onPressed: onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ← ou → ; éteinte au bout de la liste.
class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      onTap: onTap,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.bd),
          ),
          child: Icon(icon, size: 20, color: onTap == null ? c.fg4 : c.fg1),
        ),
      ),
    );
  }
}
