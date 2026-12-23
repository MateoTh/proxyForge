import '../../../../l10n/app_strings.dart';
import 'band_tile_size.dart';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../../domain/models/card_language.dart';
import '../../domain/models/printing.dart';
import '../formats.dart';
import '../forge_keys.dart';
import '../motion/motion_value.dart';
import '../motion/tile_hover.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'skeleton.dart';
import 'forge_chip.dart';
import 'zoom_button.dart';

/// Tuile d'impression (l 136, image h 190) : code + année, artiste +
/// étiquette de cadre ; filet `bd` de 1 px, sélectionnée = filet `fg1` de
/// 2 px + badge (FT-091).
class PrintingTile extends StatefulWidget {
  const PrintingTile({
    super.key,
    required this.variant,
    required this.thumbnailImage,
    required this.onTap,
    this.carried,
    this.carriedLabels,
    this.tooltip,
    this.language,
    this.inLanguage,
    this.shownLanguage,
    this.onZoom,
    this.applyAllLabel,
    this.onApplyAll,
  });

  /// FT-122 : « Aux 11 » au survol, en bas de la vignette ; `null` : rien.
  final String? applyAllLabel;
  final VoidCallback? onApplyAll;

  /// FT-084 : loupe au survol (n'applique pas).
  final VoidCallback? onZoom;

  /// FT-080 : « ×6 FR », « ×5 EN » quand des groupes de langues
  /// différentes partagent l'impression (remplace `×n`).
  final List<String>? carriedLabels;

  /// FT-080 : langue du groupe (hors anglais) et présence de l'impression
  /// dans cette langue (`null` : pas encore connue) → `FR` / « pas en FR ».
  final CardLanguage? language;
  final bool? inLanguage;

  /// FT-080 : langue de la vignette affichée (`null` : anglais).
  final String? shownLanguage;

  final ArtworkVariant variant;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  /// Exemplaires déjà portés par un groupe sur cette impression (FT-065) :
  /// badge `×n` en haut à droite.
  final int? carried;

  /// « Appliquer à 6 exemplaires » (FT-065) ; `null` : pas d'infobulle.
  final String? tooltip;

  @override
  State<PrintingTile> createState() => _PrintingTileState();
}

class _PrintingTileState extends State<PrintingTile> {
  bool _hover = false;

  /// FT-128 (MA11) : appui au toucher en cours.
  bool _pressed = false;

  void _press(PointerEvent e, bool down) {
    if (e.kind != PointerDeviceKind.touch || _pressed == down) return;
    setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final v = widget.variant;
    final p = v.shown(widget.shownLanguage);
    final lowRes = p.lang != 'en' && p.lowRes;
    final lang = widget.language;
    final inLang = widget.inLanguage;
    final label = AppStrings.of(context).frameLabel(p);
    final onZoom = widget.onZoom;
    // FT-098 (A2, P1, L2) : rien sur l'image hors la loupe ; légende
    // code + année, artiste ou « Sélectionnée », puis les puces.
    final chips = <Widget>[
      if (widget.carried case final n?)
        for (final label in widget.carriedLabels ?? ['×$n']) ForgeChip(label),
      // FT-080 : `FR` / « EN seulement ».
      if (lang != null && inLang != null)
        ForgeChip(
          inLang ? lang.tag : AppStrings.of(context).notInLanguageChip,
          key: ForgeKeys.printingLanguage(v.key),
        ),
      ?(label == null ? null : ForgeChip(label)),
      // FT-080 : image hors anglais en basse définition.
      if (lowRes)
        Tooltip(
          message: AppStrings.of(context)
              .lowResTooltip(CardLanguage.fromCode(p.lang) ?? CardLanguage.en),
          decoration: BoxDecoration(color: c.tip),
          textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: ForgeChip(
            AppStrings.of(context).lowResChip,
            key: ForgeKeys.printingLowRes(v.key),
            tone: ForgeChipTone.warn,
          ),
        ),
    ];
    final reduced = ForgeMotion.reducedOf(context);
    Widget tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) => _press(e, true),
        onPointerUp: (e) => _press(e, false),
        onPointerCancel: (e) => _press(e, false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: BandTileSize.of(context).width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                TileHover(
                  hover: _hover,
                  pressed: _pressed,
                  radius: BorderRadius.circular(ForgeRadius.card),
                  liftKey: ForgeKeys.tileLift(v.key),
                  shadowKey: ForgeKeys.tileShadow(v.key),
                  pressKey: ForgeKeys.tilePress(v.key),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Sélectionnée : filet 2 `fg1` à 2 px autour de l'image.
                      if (v.isCurrent)
                        Positioned(
                          left: -4,
                          top: -4,
                          right: -4,
                          bottom: -4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(color: c.fg1, width: 2),
                              borderRadius: BorderRadius.circular(
                                ForgeRadius.card,
                              ),
                            ),
                          ),
                        ),
                      ClipRRect(
                        key: ForgeKeys.printingImage(v.key),
                        borderRadius: BorderRadius.circular(ForgeRadius.card),
                        child: SizedBox(
                          width: BandTileSize.of(context).width,
                          height: BandTileSize.of(context).height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(color: c.sf2),
                              if (p.thumbnailUrl case final url?)
                                Image(
                                  image: widget.thumbnailImage(url),
                                  fit: BoxFit.cover,
                                  frameBuilder:
                                      (context, child, frame, wasSync) =>
                                          frame == null && !wasSync
                                          ? const SkeletonBox(
                                              radius: ForgeRadius.none,
                                            )
                                          : child,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              if (widget.applyAllLabel case final label?
                                  when _hover && widget.onApplyAll != null)
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  // FT-128 (MA11) : « Aux N » en fondu.
                                  child: FadeInOnMount(
                                    duration: ForgeMotion.pick(
                                      ForgeMotion.hover,
                                      reduced: reduced,
                                    ),
                                    child: ApplyAllButton(
                                      key: ForgeKeys.applyAllOn(v.key),
                                      label: label,
                                      onPressed: widget.onApplyAll!,
                                    ),
                                  ),
                                ),
                              if (onZoom != null &&
                                  _hover &&
                                  p.thumbnailUrl != null)
                                Positioned(
                                  right: 3,
                                  bottom: 3,
                                  child: ZoomButton(
                                    key: ForgeKeys.printingZoom(v.key),
                                    onPressed: onZoom,
                                    semanticLabel: AppStrings.of(context)
                                        .zoomPrintingSemanticLabel,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    spacing: 6,
                    children: [
                      Expanded(
                        child: Text(
                          cardCode(v.set, v.number),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg1,
                          ),
                        ),
                      ),
                      // FT-118 : un artwork sans date n'affiche pas d'année.
                      if (p.dated)
                        Text(
                          '${p.releasedAt.year}',
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg3,
                          ),
                        ),
                    ],
                  ),
                ),
                if (v.isCurrent)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    color: c.fg1,
                    child: Text(
                      AppStrings.of(context).zoomSelectedLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(
                        ForgeSize.caption,
                        color: c.bg,
                        weight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Text(
                    p.artist ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                // Une seule ligne : la dernière puce s'ellipse plutôt que d'agrandir
                // la tuile (la bande a la hauteur de la maquette).
                if (chips.isNotEmpty)
                  Row(
                    spacing: 4,
                    children: [for (final chip in chips) Flexible(child: chip)],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final tip = widget.tooltip;
    if (tip != null) {
      tile = Tooltip(
        message: tip,
        decoration: BoxDecoration(color: c.tip),
        textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: tile,
      );
    }
    return tile;
  }
}

/// « Aux 11 » (FT-122, maquette D1, K) : bouton accent de 26 en bas de la
/// vignette survolée ; libellé accessible « Appliquer à tous les
/// exemplaires ».
class ApplyAllButton extends StatelessWidget {
  const ApplyAllButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Semantics(
      // Comme la loupe : un nœud à part de sa tuile, avec sa propre action.
      container: true,
      button: true,
      onTap: onPressed,
      label: AppStrings.of(context).applyAllSemantics,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            color: c.pr,
            child: Text(
              label,
              style: ForgeText.ui(
                ForgeSize.caption,
                color: c.onAccent,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
