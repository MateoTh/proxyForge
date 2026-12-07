import 'package:flutter/material.dart';

import '../../domain/models/card_language.dart';
import '../../domain/models/printing.dart';
import '../formats.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'skeleton.dart';
import 'zoom_button.dart';

/// Tuile d'impression (l 136, image h 190) : code + année, artiste +
/// étiquette de cadre ; sélectionnée = anneau `pr` + badge.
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
    this.onHover,
  });

  /// FT-084 : loupe au survol (n'applique pas) ; survol remonté pour Espace.
  final VoidCallback? onZoom;
  final ValueChanged<bool>? onHover;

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

  @override
  void dispose() {
    // FT-084 : pas de survol périmé quand la bande se ferme sous le pointeur.
    if (_hover) widget.onHover?.call(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final v = widget.variant;
    final p = v.shown(widget.shownLanguage);
    final lowRes = p.lang != 'en' && p.lowRes;
    final lang = widget.language;
    final inLang = widget.inLanguage;
    final ring = v.isCurrent || _hover;
    final label = frameLabel(p);
    final onZoom = widget.onZoom;
    Widget tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() => _hover = true);
        widget.onHover?.call(true);
      },
      onExit: (_) {
        setState(() => _hover = false);
        widget.onHover?.call(false);
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 136,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Container(
                height: 190,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: ring ? c.pr : c.hl,
                      spreadRadius: ring ? 2 : 1,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: c.hl),
                      if (p.thumbnailUrl case final url?)
                        Image(
                          image: widget.thumbnailImage(url),
                          fit: BoxFit.cover,
                          frameBuilder: (context, child, frame, wasSync) =>
                              frame == null && !wasSync
                              ? const SkeletonBox(radius: 0)
                              : child,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      if (widget.carried case final n?)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            spacing: 4,
                            children: [
                              for (final label
                                  in widget.carriedLabels ?? ['×$n'])
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.sf,
                                    border: Border.all(color: c.hl),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    label,
                                    style: ForgeText.mono(
                                      12,
                                      color: c.fg1,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      // FT-080 : image hors anglais en basse définition.
                      if (lowRes)
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: Tooltip(
                            message: lowResTooltip(
                              CardLanguage.fromCode(p.lang) ?? CardLanguage.en,
                            ),
                            child: Container(
                              key: ForgeKeys.printingLowRes(v.key),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: c.sf,
                                border: Border.all(color: c.wa),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Icon(
                                ForgeIcons.imageOff,
                                size: 13,
                                color: c.wa,
                              ),
                            ),
                          ),
                        ),
                      if (onZoom != null && _hover && p.thumbnailUrl != null)
                        Positioned(
                          right: lowRes ? 34 : 3,
                          bottom: 3,
                          child: ZoomButton(
                            key: ForgeKeys.printingZoom(v.key),
                            onPressed: onZoom,
                            semanticLabel: zoomPrintingSemanticLabel,
                          ),
                        ),
                      if (v.isCurrent)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.pr,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Sélectionnée',
                              style: ForgeText.ui(
                                11,
                                color: Colors.white,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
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
                  // FT-080 : `FR` / « pas en FR ».
                  if (lang != null && inLang != null)
                    Flexible(
                      child: Container(
                        key: ForgeKeys.printingLanguage(v.key),
                        padding: EdgeInsets.symmetric(
                          horizontal: inLang ? 5 : 0,
                          vertical: 1,
                        ),
                        decoration: inLang
                            ? BoxDecoration(
                                color: c.prbg,
                                borderRadius: BorderRadius.circular(4),
                              )
                            : null,
                        child: Text(
                          inLang ? lang.tag : notInLanguage(lang),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: inLang
                              ? ForgeText.mono(
                                  11,
                                  color: c.prt,
                                  weight: FontWeight.w500,
                                )
                              : ForgeText.ui(11, color: c.fg4),
                        ),
                      ),
                    ),
                ],
              ),
              Transform.translate(
                offset: const Offset(0, -2),
                child: Row(
                  spacing: 6,
                  children: [
                    Expanded(
                      child: Text(
                        p.artist ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(13, color: c.fg3),
                      ),
                    ),
                    if (label != null)
                      // L'étiquette reste entière (≤ 100 px), c'est l'artiste
                      // qui s'ellipse — comme la maquette.
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 100),
                        child: Container(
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
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(
                              11,
                              color: c.prt,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final tip = widget.tooltip;
    if (tip != null) {
      tile = Tooltip(
        message: tip,
        decoration: BoxDecoration(
          color: c.tip,
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: ForgeText.ui(12, color: c.tipFg),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: tile,
      );
    }
    return tile;
  }
}
