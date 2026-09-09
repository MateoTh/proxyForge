import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../cubit/forge_state.dart';
import 'card_tile.dart';
import 'skeleton.dart';

/// Grille `auto-fill minmax(136, 1fr)`, `gap 14 × 12`, défilante.
class PreviewGrid extends StatelessWidget {
  const PreviewGrid({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onOpen,
    this.embedded = false,
  });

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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + columnGap) / (minTileWidth + columnGap))
            .floor()
            .clamp(1, 12);
        final tileWidth = (width - columnGap * (columns - 1)) / columns;
        final delegate = SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: rowGap,
          crossAxisSpacing: columnGap,
          mainAxisExtent: tileWidth * 88 / 63 + captionHeight,
        );
        final count = preview.loading
            ? preview.skeletonCount
            : preview.cards.length;
        return GridView.builder(
          shrinkWrap: embedded,
          physics: embedded ? const NeverScrollableScrollPhysics() : null,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          gridDelegate: delegate,
          itemCount: count,
          itemBuilder: (context, i) {
            if (preview.loading) return const SkeletonTile.grid();
            final card = preview.cards[i];
            return CardTile(
              key: ValueKey('tile-${card.key.value}'),
              card: card,
              thumbnailImage: thumbnailImage,
              open: preview.open == card.key,
              onTap: card.oracleId == null ? null : () => onOpen(card.key),
            );
          },
        );
      },
    );
  }
}
