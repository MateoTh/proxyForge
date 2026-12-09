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
/// `bd`, fond `sf`, sans arrondi, débord de 6 px autour des tuiles (8 en
/// bas) ; contour `fg1` de 2 px quand un de ses groupes est ouvert (FT-091 :
/// l'orange reste sur la tuile ouverte).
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

  /// FT-084 : face affichée et loupe.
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
        // FT-098 (P2) : filet `fg3` à 5 px autour du groupe, sans fond ;
        // ouvert : filet 2 `fg1`.
        Positioned(
          left: -5,
          top: -5,
          right: -5,
          bottom: -5,
          child: DecoratedBox(
            key: ForgeKeys.cardGroupOutline(groups.first.groupId),
            decoration: BoxDecoration(
              border: Border.all(
                color: anyOpen ? c.fg1 : c.fg3,
                width: anyOpen ? 2 : 1,
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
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
                    ),
                  ),
              ],
            ),
            // FT-098 (P2) : le nom une fois, puis « 2 × 2ED 162 · 2 × STA 42 ».
            Text(
              groups.first.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
            Transform.translate(
              offset: const Offset(0, -4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 18),
                child: Row(
                  spacing: 6,
                  children: [
                    Flexible(
                      child: Text(
                        splitCodesLegend([
                          for (final g in groups) (qty: g.qty, code: g.code),
                        ]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                      ),
                    ),
                    if (groups.any((g) => g.modified)) const ModifiedDot(),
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
