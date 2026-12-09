import 'package:flutter/material.dart';

import '../../domain/models/card_language.dart';
import '../../domain/models/printing.dart';
import '../formats.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'skeleton.dart';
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
  });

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

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final v = widget.variant;
    final p = v.shown(widget.shownLanguage);
    final lowRes = p.lang != 'en' && p.lowRes;
    final lang = widget.language;
    final inLang = widget.inLanguage;
    final label = frameLabel(p);
    final onZoom = widget.onZoom;
    // FT-098 (A2, P1, L2) : rien sur l'image hors la loupe ; légende
    // code + année, artiste ou « Sélectionnée », puis les puces.
    final chips = <Widget>[
      if (widget.carried case final n?)
        for (final label in widget.carriedLabels ?? ['×$n']) _Chip(label),
      // FT-080 : `FR` / « EN seulement ».
      if (lang != null && inLang != null)
        _Chip(
          inLang ? lang.tag : notInLanguageChip,
          key: ForgeKeys.printingLanguage(v.key),
        ),
      ?(label == null ? null : _Chip(label)),
      // FT-080 : image hors anglais en basse définition.
      if (lowRes)
        Tooltip(
          message: lowResTooltip(
            CardLanguage.fromCode(p.lang) ?? CardLanguage.en,
          ),
          decoration: BoxDecoration(color: c.tip),
          textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: _Chip(
            lowResChip,
            key: ForgeKeys.printingLowRes(v.key),
            warn: true,
          ),
        ),
    ];
    Widget tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 136,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Stack(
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
                          borderRadius: BorderRadius.circular(ForgeRadius.card),
                        ),
                      ),
                    ),
                  ClipRRect(
                    key: ForgeKeys.printingImage(v.key),
                    borderRadius: BorderRadius.circular(ForgeRadius.card),
                    child: SizedBox(
                      width: 136,
                      height: 190,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: c.sf2),
                          if (p.thumbnailUrl case final url?)
                            Image(
                              image: widget.thumbnailImage(url),
                              fit: BoxFit.cover,
                              frameBuilder: (context, child, frame, wasSync) =>
                                  frame == null && !wasSync
                                  ? const SkeletonBox(radius: ForgeRadius.none)
                                  : child,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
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
                                semanticLabel: zoomPrintingSemanticLabel,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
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
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                      ),
                    ),
                    Text(
                      '${p.releasedAt.year}',
                      style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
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
                    zoomSelectedLabel,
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

/// Puce `.chip` de la maquette (FT-098) : mono 12, hauteur 18, fond `sf2` ;
/// [warn] : `.chip.wa`, filet et texte `wa`.
class _Chip extends StatelessWidget {
  const _Chip(this.label, {super.key, this.warn = false});

  final String label;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: warn ? null : c.sf2,
        border: warn ? Border.all(color: c.wa) : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ForgeText.mono(
          ForgeSize.caption,
          color: warn ? c.wa : c.fg1,
        ).copyWith(height: 1),
      ),
    );
  }
}
