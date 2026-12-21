import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_radius.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../../../forge/presentation/widgets/card_tile.dart'
    show ThumbnailImage;
import '../../../domain/models/token_art.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Vignette de résultat (FT-071, maquette rangées 3 et 10) : illustration
/// 626:457 rayon `ForgeRadius.card` (`cover`, fond `sf2`), nom 13/700 + F/E
/// mono, type sans
/// « Token », code mono, artiste.
class TokenResultTile extends StatelessWidget {
  const TokenResultTile({
    super.key,
    required this.index,
    required this.art,
    required this.thumbnailImage,
    required this.onTap,
  });

  final int index;
  final TokenArt art;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final pt = art.hasPowerToughness ? '${art.power}/${art.toughness}' : null;
    final artist = art.artist;
    return GestureDetector(
      key: TokenPrintKeys.resultTile(index),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 7,
        children: [
          ClipRRect(
            key: TokenPrintKeys.resultArt(index),
            borderRadius: BorderRadius.circular(ForgeRadius.card),
            child: AspectRatio(
              aspectRatio: 626 / 457,
              child: ColoredBox(
                color: c.sf2,
                child: Image(
                  image: thumbnailImage(art.artCropUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 1,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 6,
                children: [
                  Expanded(
                    child: Text(
                      art.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(
                        13,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (pt != null)
                    Text(
                      pt,
                      style: ForgeText.mono(
                        12,
                        color: c.fg2,
                        weight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
              Text(
                AppStrings.of(context).gridTypeLine(art.typeLine),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(12, color: c.fg3),
              ),
              Text(
                tokenCodeLabel(art.set, art.number),
                style: ForgeText.mono(12, color: c.fg3),
              ),
              if (artist != null)
                Text(
                  artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(11.5, color: c.fg4),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
