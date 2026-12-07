import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import '../../domain/models/card_language.dart';
import 'card_tile.dart';

/// Cadre d'une carte répartie (FT-065, maquette refs/exemplaires I) : ses
/// groupes côte à côte, puis le nom une seule fois et `11 = 5 + 6`. Bordure
/// `bd`, fond `sf`, radius 12, débord de 6 px autour des tuiles (8 en bas) ;
/// contour `pr` quand un de ses groupes est ouvert.
class CardGroupFrame extends StatelessWidget {
  const CardGroupFrame({
    super.key,
    required this.groups,
    required this.thumbnailImage,
    required this.open,
    required this.onOpen,
    this.gap = 12,
    this.frameBadges = false,
    this.designCount,
    this.onDropImage,
    this.preferredLanguage = CardLanguage.en,
    this.zoom,
  });

  /// FT-084 : face affichée, loupe, survol, focus.
  final TileZoomHooks? zoom;

  /// FT-077 : nombre de designs proposés pour un groupe, et dépôt d'image.
  final int Function(PreviewCard card)? designCount;
  final void Function(CardKey key, String path)? onDropImage;

  /// FT-079 : langue préférée, pour le repère « EN » choisi à la main.
  final CardLanguage preferredLanguage;

  final List<PreviewCard> groups;
  final ThumbnailImage thumbnailImage;
  final CardKey? open;
  final void Function(CardKey key) onOpen;
  final double gap;

  /// FT-063 : badges ⓘ des cadres non reconnus.
  final bool frameBadges;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final anyOpen = groups.any((g) => g.key == open);
    return Stack(
      key: ForgeKeys.cardGroup(groups.first.groupId),
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -6,
          top: -6,
          right: -6,
          bottom: -8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.sf,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: anyOpen ? c.pr : c.bd,
                width: anyOpen ? 2 : 1,
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: gap,
              children: [
                for (final g in groups)
                  Expanded(
                    child: CardTile(
                      key: ValueKey('tile-${g.key.value}'),
                      card: g,
                      thumbnailImage: thumbnailImage,
                      open: g.key == open,
                      grouped: true,
                      frameBadge: frameBadges && g.unknownFrame,
                      designCount: designCount?.call(g) ?? 0,
                      preferredLanguage: preferredLanguage,
                      onDropImage: onDropImage == null
                          ? null
                          : (path) => onDropImage!(g.key, path),
                      onTap: () => onOpen(g.key),
                      flipped: zoom?.flipped.contains(g.key) ?? false,
                      onFlip: zoom == null ? null : () => zoom!.onFlip(g.key),
                      onZoom: zoom == null || !TileZoomHooks.zoomable(g)
                          ? null
                          : () => zoom!.onZoom(g.key),
                      onHover: zoom == null
                          ? null
                          : (h) => zoom!.onHover(g.key, h),
                      onSpace: zoom == null ? null : () => zoom!.onSpace(g.key),
                      focusNode: zoom?.focusNodeFor(g.key),
                    ),
                  ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        groups.first.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          13,
                          color: c.fg1,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      splitLegend([for (final g in groups) g.qty]),
                      style: ForgeText.mono(12, color: c.fg3),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
