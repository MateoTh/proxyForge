import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../cubit/forge_state.dart';
import 'card_group_frame.dart';
import 'card_tile.dart';
import 'skeleton.dart';

/// Grille `auto-fill minmax(136, 1fr)`, `gap 14 × 12`. FT-065 : une carte
/// répartie occupe autant de cases que de groupes, dans un cadre qui ne se
/// coupe jamais entre deux rangées — il passe à la suivante s'il manque de
/// place, et remplit une rangée entière (tuiles rétrécies) s'il a plus de
/// groupes que de colonnes.
class PreviewGrid extends StatelessWidget {
  const PreviewGrid({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onOpen,
    this.embedded = false,
    this.frameBadges = false,
    this.onDropImage,
    this.zoom,
  });

  /// FT-084 : face affichée, loupe, survol, focus.
  final TileZoomHooks? zoom;

  /// FT-077 : image déposée sur la tuile d'une carte (desktop).
  final void Function(CardKey key, String path)? onDropImage;

  /// FT-063 : badges ⓘ des cadres non reconnus (illustration sous 100 %).
  final bool frameBadges;

  static const double minTileWidth = 136;
  static const double columnGap = 12;
  static const double rowGap = 14;

  /// Hauteur du texte sous l'image : nom 13×1.4 + 6 − 3 + code 12×1.4 + marge.
  static const double captionHeight = 48;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final void Function(CardKey key) onOpen;

  /// Dans le défilement commun de l'Aperçu (FT-022) : hauteur au contenu,
  /// c'est le parent qui défile.
  final bool embedded;

  /// Cartes consécutives de même `groupId` : une case, ou un cadre.
  static List<List<PreviewCard>> items(List<PreviewCard> cards) {
    final out = <List<PreviewCard>>[];
    for (final c in cards) {
      if (out.isNotEmpty && out.last.first.groupId == c.groupId) {
        out.last.add(c);
      } else {
        out.add([c]);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 12;
        final columns = ((width + columnGap) / (minTileWidth + columnGap))
            .floor()
            .clamp(1, 12);
        final tileWidth = (width - columnGap * (columns - 1)) / columns;
        double span(int k) => tileWidth * k + columnGap * (k - 1);

        final rows = <List<(double, Widget)>>[[]];
        var used = 0;
        void place(int k, Widget child) {
          final cells = k.clamp(1, columns);
          if (used > 0 && used + cells > columns) {
            rows.add([]);
            used = 0;
          }
          rows.last.add((span(cells), child));
          used += cells;
        }

        if (preview.loading) {
          for (var i = 0; i < preview.skeletonCount; i++) {
            place(
              1,
              SizedBox(
                height: tileWidth * 88 / 63 + captionHeight,
                child: const SkeletonTile.grid(),
              ),
            );
          }
        } else {
          for (final item in items(preview.cards)) {
            final card = item.first;
            place(
              item.length,
              item.length == 1
                  ? CardTile(
                      key: ValueKey('tile-${card.key.value}'),
                      card: card,
                      thumbnailImage: thumbnailImage,
                      open: preview.open == card.key,
                      frameBadge: frameBadges && card.unknownFrame,
                      designCount: preview.designCount(card),
                      preferredLanguage: preview.preferredLanguage,
                      onDropImage: onDropImage == null || card.oracleId == null
                          ? null
                          : (path) => onDropImage!(card.key, path),
                      onTap: card.oracleId == null
                          ? null
                          : () => onOpen(card.key),
                      flipped: zoom?.flipped.contains(card.key) ?? false,
                      onFlip: zoom == null
                          ? null
                          : () => zoom!.onFlip(card.key),
                      onZoom: zoom == null || !TileZoomHooks.zoomable(card)
                          ? null
                          : () => zoom!.onZoom(card.key),
                      onHover: zoom == null
                          ? null
                          : (h) => zoom!.onHover(card.key, h),
                      onSpace: zoom == null
                          ? null
                          : () => zoom!.onSpace(card.key),
                      focusNode: zoom?.focusNodeFor(card.key),
                    )
                  : CardGroupFrame(
                      groups: item,
                      thumbnailImage: thumbnailImage,
                      open: preview.open,
                      onOpen: onOpen,
                      gap: columnGap,
                      frameBadges: frameBadges,
                      designCount: preview.designCount,
                      onDropImage: onDropImage,
                      preferredLanguage: preview.preferredLanguage,
                      zoom: zoom,
                    ),
            );
          }
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: rowGap,
            children: [
              for (final row in rows)
                if (row.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: columnGap,
                    children: [
                      for (final (w, child) in row)
                        SizedBox(width: w, child: child),
                    ],
                  ),
            ],
          ),
        );
      },
    );
    return embedded ? grid : SingleChildScrollView(child: grid);
  }
}
