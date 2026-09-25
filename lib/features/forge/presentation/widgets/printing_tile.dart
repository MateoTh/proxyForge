import 'package:flutter/material.dart';

import '../../domain/models/printing.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'skeleton.dart';

/// Tuile d'impression (l 136, image h 190) : code + année, artiste +
/// étiquette de cadre ; sélectionnée = anneau `pr` + badge.
class PrintingTile extends StatefulWidget {
  const PrintingTile({
    super.key,
    required this.variant,
    required this.thumbnailImage,
    required this.onTap,
    this.carried,
    this.tooltip,
  });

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
    final p = v.primary;
    final ring = v.isCurrent || _hover;
    final label = frameLabel(p);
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
                          child: Container(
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
                              '×$n',
                              style: ForgeText.mono(
                                12,
                                color: c.fg1,
                                weight: FontWeight.w500,
                              ),
                            ),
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
