import '../../../../l10n/app_strings.dart';

import 'dart:math' as math;

import 'band_tile_size.dart';

import 'package:flutter/material.dart';

import '../../domain/models/printing.dart';
import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_chip.dart';
import 'skeleton.dart';
import 'zoom_button.dart';

/// FT-123 : hauteur de la ligne de titre d'une catégorie (titre + 8).
const double categoryTitleHeight = 28;

/// FT-123 (maquette B, E1, K) : titre d'une catégorie dépliée — chevron
/// vers la gauche, titre en gras, nombre, précision ; un bouton « Replier
/// … » quand [onToggle] est donné, un simple titre sinon (« Cet
/// exemplaire »).
class CategoryTitle extends StatelessWidget {
  const CategoryTitle({
    super.key,
    required this.title,
    this.count,
    this.note,
    this.busy,
    this.onToggle,
    this.toggleKey,
    this.showChevron = true,
    this.chevronTurns = 0,
    this.chevronKey,
  });

  final String title;
  final String? count;
  final String? note;

  /// FT-138 : « recherche… » derrière un arc qui tourne.
  final String? busy;
  final VoidCallback? onToggle;
  final Key? toggleKey;

  /// FT-128 (MA3) : pendant le repli, le chevron est dessiné par-dessus
  /// (il passe de la ligne de titre à la bande) : sa place reste vide.
  final bool showChevron;

  /// FT-128 (MA3) : demi-tour du chevron (0,5 : vers la droite).
  final double chevronTurns;
  final Key? chevronKey;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final row = SizedBox(
      height: 20,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (onToggle != null)
            Opacity(
              opacity: showChevron ? 1 : 0,
              child: Transform.rotate(
                key: chevronKey,
                angle: chevronTurns * 2 * math.pi,
                child: Icon(ForgeIcons.chevLeft, size: 16, color: c.fg1),
              ),
            ),
          Text(
            title,
            maxLines: 1,
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          if (count case final n?)
            Text(n, style: ForgeText.mono(ForgeSize.caption, color: c.fg2)),
          if (busy case final b?) ...[
            SpinningLoader(size: 12, color: c.fg2),
            Text(b, style: ForgeText.ui(ForgeSize.caption, color: c.fg2)),
          ],
          if (note case final n?)
            // La mention de la source, longue, s'ellipse dans une fenêtre
            // très étroite.
            Flexible(
              child: Text(
                n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.caption, color: c.fg2),
              ),
            ),
        ],
      ),
    );
    final toggle = onToggle;
    if (toggle == null) return row;
    return Semantics(
      button: true,
      label: AppStrings.of(context)
          .categoryToggleLabel(title, collapsed: false),
      value: note,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: toggleKey,
          behavior: HitTestBehavior.opaque,
          onTap: toggle,
          child: row,
        ),
      ),
    );
  }
}

/// FT-123 (maquette R2–R4, K) : catégorie repliée — bande verticale de 36,
/// fond `sf2`, chevron vers la droite en haut (à la place du chevron
/// déplié), titre à la verticale (lu de bas en haut), nombre.
class CollapsedCategory extends StatelessWidget {
  const CollapsedCategory({
    super.key,
    required this.title,
    required this.count,
    required this.onToggle,
    this.subtitle,
    this.toggleKey,
    this.showChevron = true,
  });

  static const double width = 36;

  /// FT-138 : largeur avec un [subtitle] à côté du titre.
  static const double wideWidth = 58;

  final String title;

  /// FT-138 : précision en gris, à gauche du titre.
  final String? subtitle;
  final String count;
  final VoidCallback onToggle;
  final Key? toggleKey;

  /// FT-128 (MA3) : pendant le repli, le chevron est dessiné par-dessus.
  final bool showChevron;

  Widget _verticalTitle(ForgeColors c) => RotatedBox(
    quarterTurns: 3,
    child: Text(
      title,
      maxLines: 1,
      style: ForgeText.ui(
        ForgeSize.body,
        color: c.fg1,
        weight: FontWeight.w700,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Semantics(
      button: true,
      label: AppStrings.of(context).categoryToggleLabel(title, collapsed: true),
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: toggleKey,
          behavior: HitTestBehavior.opaque,
          onTap: onToggle,
          child: Container(
            width: subtitle == null ? width : wideWidth,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: c.sf2,
            child: Column(
              spacing: 10,
              children: [
                Opacity(
                  opacity: showChevron ? 1 : 0,
                  child: Icon(ForgeIcons.chevRight, size: 16, color: c.fg1),
                ),
                if (subtitle case final subtitle?)
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 6,
                      children: [
                        RotatedBox(
                          quarterTurns: 3,
                          // Une petite fenêtre la réduit, sans la couper.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              style: ForgeText.ui(
                                ForgeSize.caption,
                                color: c.fg2,
                              ),
                            ),
                          ),
                        ),
                        _verticalTitle(c),
                      ],
                    ),
                  )
                else
                  _verticalTitle(c),
                if (count.isNotEmpty)
                  Text(
                    count,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg2),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Sélectionnée », en inverse, sous une vignette.
class SelectedLabel extends StatelessWidget {
  const SelectedLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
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
    );
  }
}

/// FT-123 : vignette d'un art porté par des exemplaires (« Cet
/// exemplaire », « Déjà appliqués »), tirée du groupe du deck : image dans
/// sa langue, code ; année et cadre quand le catalogue est là ([variant]) ;
/// « Sélectionnée » ou [note] (« 4 exemplaires ») ; la langue explicite.
class CopyArtTile extends StatefulWidget {
  const CopyArtTile({
    super.key,
    required this.group,
    required this.thumbnailImage,
    this.variant,
    this.selected = false,
    this.note,
    this.onTap,
    this.onZoom,
  });

  final PreviewCard group;
  final ArtworkVariant? variant;
  final ThumbnailImage thumbnailImage;
  final bool selected;
  final String? note;
  final VoidCallback? onTap;
  final VoidCallback? onZoom;

  @override
  State<CopyArtTile> createState() => _CopyArtTileState();
}

class _CopyArtTileState extends State<CopyArtTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final g = widget.group;
    final primary = widget.variant?.primary;
    final frame = primary == null
        ? null
        : AppStrings.of(context).frameLabel(primary);
    final url = g.thumbnailUrl;
    // FT-126 : une vignette de téléphone (64 de large) n'a pas la place du
    // cadre ; la langue et « Perso » restent.
    final roomy = BandTileSize.of(context).width >= 90;
    // FT-138 : « MPC · Dom » y prend deux lignes, et dit déjà la source.
    final mpcLines = g.hasMpc && !roomy ? 2 : 1;
    final chips = <Widget>[
      // FT-138 (Q7) : une carte tout en images MPC n'a pas de langue à dire.
      if (g.explicitLang case final lang? when !g.isFullyMpc)
        ForgeChip(lang.tag),
      if (g.design != null)
        ForgeChip(AppStrings.of(context).persoLabel, tone: ForgeChipTone.inv)
      else if (frame != null && roomy)
        ForgeChip(frame),
    ];
    return MouseRegion(
      cursor: widget.onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: BandTileSize.of(context).width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  if (widget.selected)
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
                    borderRadius: BorderRadius.circular(ForgeRadius.card),
                    child: SizedBox(
                      width: BandTileSize.of(context).width,
                      height: BandTileSize.of(context).height,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: c.sf2),
                          if (url != null)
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
                          if (widget.onZoom case final zoom? when _hover)
                            Positioned(
                              right: 3,
                              bottom: 3,
                              child: ZoomButton(
                                onPressed: zoom,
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
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  spacing: 6,
                  children: [
                    Expanded(
                      child: Text(
                        g.design?.name ??
                            g.mpcLabel ??
                            cardCode(g.set, g.number),
                        maxLines: mpcLines,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                      ),
                    ),
                    // FT-126 : une vignette de téléphone (64 de large) garde
                    // le code seul (maquette JB).
                    if (primary != null &&
                        primary.dated &&
                        g.design == null &&
                        roomy)
                      Text(
                        '${primary.releasedAt.year}',
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                      ),
                  ],
                ),
              ),
              if (widget.selected)
                const SelectedLabel()
              else if (widget.note case final note?)
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg1),
                ),
              if (g.hasMpc && roomy || chips.isNotEmpty)
                Row(
                  spacing: 4,
                  children: [
                    if (g.hasMpc && roomy)
                      Flexible(
                        child: Text(
                          AppStrings.of(context).mpcTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                        ),
                      ),
                    for (final chip in chips) Flexible(child: chip),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// FT-123 (maquette H5) : « Impressions indisponibles » dans la catégorie
/// « Impressions ».
class PrintingsUnavailable extends StatelessWidget {
  const PrintingsUnavailable({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      width: 340,
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              AppStrings.of(context).printingsUnavailableTitle,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
            ),
            Text(
              AppStrings.of(context).printingsUnavailableBody,
              style: ForgeText.ui(ForgeSize.body, color: c.fg2),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onRetry,
                child: Text(
                  AppStrings.of(context).printingsRetry,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: c.fg1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
