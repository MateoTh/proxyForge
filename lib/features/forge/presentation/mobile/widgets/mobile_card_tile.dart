import 'package:flutter/material.dart';

import '../../../domain/models/card_language.dart';

import '../../cubit/forge_state.dart';
import '../../../domain/models/deck_entry.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart'
    show DfcBadge, ModifiedDot, ThumbnailImage;
import '../../widgets/design_tiles.dart' show PersoLabel;
import '../mobile_keys.dart';
import '../../widgets/skeleton.dart';

/// Tuile de la grille mobile (maquette rangée 2) : image 63:88 radius 10,
/// anneau `hl` (ouverte : 2 `bg` + 4 `pr`), badge `×N` haut-droite, coche
/// « modifiée » haut-gauche, nom 13/500, code mono 12 + point `pr`.
class MobileCardTile extends StatefulWidget {
  const MobileCardTile({
    super.key,
    required this.card,
    required this.thumbnailImage,
    required this.open,
    this.onTap,
    this.grouped = false,
    this.designCount = 0,
  });

  /// FT-077 : designs proposés pour la carte (indicateur après le code).
  final int designCount;

  final PreviewCard card;
  final ThumbnailImage thumbnailImage;
  final bool open;

  /// Tuile d'un groupe d'une carte répartie (FT-065) : sans nom, `×n`
  /// toujours.
  final bool grouped;

  /// `null` : pas d'autres impressions connues, tuile inerte.
  final VoidCallback? onTap;

  /// Hauteur du texte sous l'image : nom 13 × 1.4 + 6 − 3 + code 12 × 1.4,
  /// arrondie au-dessus (les polices de repli sont plus hautes qu'Inter).
  static const double captionHeight = 48;

  @override
  State<MobileCardTile> createState() => _MobileCardTileState();
}

class _MobileCardTileState extends State<MobileCardTile> {
  /// Le verso est affiché (FT-064) ; local à la tuile.
  bool _flipped = false;

  @override
  void didUpdateWidget(MobileCardTile old) {
    super.didUpdateWidget(old);
    if (old.card.key != widget.card.key) _flipped = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = widget.card;
    final open = widget.open;
    final backUrl = card.backThumbnailUrl;
    final flipped = _flipped && backUrl != null;
    final shown = flipped ? backUrl : card.thumbnailUrl;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              // CSS : `0 0 0 2px bg, 0 0 0 4px pr` — la première ombre est
              // au-dessus ; Flutter peint dans l'ordre de la liste.
              boxShadow: open
                  ? [
                      BoxShadow(color: c.pr, spreadRadius: 4),
                      BoxShadow(color: c.bg, spreadRadius: 2),
                    ]
                  : [BoxShadow(color: c.hl, spreadRadius: 1)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 63 / 88,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: c.hl),
                    if (shown case final url?)
                      Image(
                        image: widget.thumbnailImage(url),
                        fit: BoxFit.cover,
                        frameBuilder: (context, child, frame, wasSync) =>
                            frame == null && !wasSync
                            ? const SkeletonBox(radius: 0)
                            : child,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    // FT-049 AC-9 : plus de coche sur la tuile modifiée — le
                    // point `pr` sous l'image suffit ; la coche reste dans la
                    // feuille des impressions.
                    if (card.qty > 1 || widget.grouped)
                      Positioned(top: 8, right: 8, child: _QtyBadge(card.qty)),
                    // FT-079 : basse définition dite en toutes lettres
                    // (pas d'upscale sur mobile).
                    if (card.lowRes && card.design == null)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.wabg,
                            border: Border.all(color: c.wa),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            lowResMobileLabel,
                            style: ForgeText.ui(
                              11,
                              color: c.wa,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    // FT-064 : haut-gauche libre depuis FT-049 ; cible de
                    // 38 × 38 depuis le coin, verso seulement s'il est connu.
                    if (card.dfc)
                      Positioned(
                        top: 0,
                        left: 0,
                        child: backUrl == null
                            ? const Padding(
                                padding: EdgeInsets.all(8),
                                child: DfcBadge(),
                              )
                            : Semantics(
                                button: true,
                                label: dfcFlipLabel(flipped: flipped),
                                child: GestureDetector(
                                  key: MobileKeys.cardFlip(card.key),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      setState(() => _flipped = !_flipped),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: DfcBadge(flipped: flipped),
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (!widget.grouped)
            Text(
              card.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
            ),
          Transform.translate(
            offset: const Offset(0, -3),
            child: Row(
              spacing: 6,
              children: [
                // FT-077 : un design remplace le code par « Perso · nom ».
                if (card.design case final design?) ...[
                  const PersoLabel(),
                  Flexible(
                    child: Text(
                      design.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(12, color: c.fg3),
                    ),
                  ),
                ] else
                  Flexible(
                    child: Text(
                      card.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.mono(12, color: c.fg3),
                    ),
                  ),
                // FT-079 : code langue, ou « EN » ambre (repli).
                if (card.design == null &&
                    (card.fallback || card.lang != CardLanguage.en))
                  Container(
                    key: MobileKeys.cardLanguage(card.key),
                    padding: EdgeInsets.symmetric(
                      horizontal: card.fallback ? 4 : 0,
                    ),
                    decoration: card.fallback
                        ? BoxDecoration(
                            color: c.wabg,
                            borderRadius: BorderRadius.circular(4),
                          )
                        : null,
                    child: Text(
                      card.fallback ? CardLanguage.en.tag : card.lang.tag,
                      style: ForgeText.mono(
                        12,
                        color: card.fallback ? c.wa : c.fg2,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (card.modified) const ModifiedDot(),
                if (widget.designCount > 0)
                  Row(
                    key: MobileKeys.designCount(card.key),
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      Icon(ForgeIcons.images, size: 13, color: c.prt),
                      Text(
                        '${widget.designCount}',
                        style: ForgeText.mono(12, color: c.prt),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyBadge extends StatelessWidget {
  const _QtyBadge(this.qty);

  final int qty;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '×$qty',
        style: ForgeText.mono(12, color: c.fg1, weight: FontWeight.w500),
      ),
    );
  }
}

/// Coche 24 × 24 radius 7 `pr` : carte modifiée (grille) ou impression
/// courante (feuille).
class CheckBadge extends StatelessWidget {
  const CheckBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.pr,
        borderRadius: BorderRadius.circular(7),
      ),
      child: const Icon(ForgeIcons.check, size: 14, color: Colors.white),
    );
  }
}

/// Cadre d'une carte répartie sur mobile (FT-065, maquette H2) : pleine
/// largeur de la grille, groupes côte à côte (gap 14), nom une fois et
/// `11 = 5 + 6` ; radius 14, débord 6 (8 en bas), contour `pr` si ouvert.
class MobileCardGroupFrame extends StatelessWidget {
  const MobileCardGroupFrame({
    super.key,
    required this.groups,
    required this.thumbnailImage,
    required this.open,
    required this.onOpen,
  });

  final List<PreviewCard> groups;
  final ThumbnailImage thumbnailImage;
  final CardKey? open;
  final void Function(CardKey key) onOpen;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final anyOpen = groups.any((g) => g.key == open);
    return Stack(
      key: MobileKeys.cardGroup(groups.first.groupId),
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
              borderRadius: BorderRadius.circular(14),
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
              spacing: 14,
              children: [
                for (final g in groups)
                  Expanded(
                    child: MobileCardTile(
                      key: MobileKeys.cardTile(g.key),
                      card: g,
                      thumbnailImage: thumbnailImage,
                      open: g.key == open,
                      grouped: true,
                      onTap: () => onOpen(g.key),
                    ),
                  ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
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
          ],
        ),
      ],
    );
  }
}
