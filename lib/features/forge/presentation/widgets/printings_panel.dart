import 'package:flutter/material.dart';

import '../../domain/art_filters.dart';
import '../../domain/game/game_id.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/design.dart';
import '../../domain/models/printing.dart';
import '../../domain/printing_strip.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'art_category.dart';
import 'art_filters_bar.dart';
import 'band_tile_size.dart';
import 'design_tiles.dart';
import 'forge_buttons.dart';
import 'horizontal_strip.dart';
import 'language_selector.dart';
import 'printing_tile.dart';
import 'skeleton.dart';
import 'game_scope.dart';

/// Panneau ancré au-dessus du pied (h 316) : en-tête nom + méta + `x`, bande
/// horizontale d'impressions, ou squelettes, ou « indisponibles ».
class PrintingsPanel extends StatelessWidget {
  const PrintingsPanel({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
    this.onApplyCount,
    this.onRegroup,
    this.onImportDesign,
    this.onSelectDesign,
    this.onRevert,
    this.onDropImage,
    this.onLanguage,
    this.onRetryLanguages,
    this.onZoomPrinting,
    this.onStepCopy,
    this.onApplyAll,
    this.onApplyVariantToAll,
    this.collapsed = const {},
    this.onToggleCategory,
    this.onApplyArt,
    this.onApplyDesignToAll,
    this.onFullArtFilter,
    this.onSetFilter,
    this.onArtistFilter,
    this.onClearFilters,
  });

  /// FT-124 : filtres de « Impressions » ; `null` : pas de ligne.
  final ValueChanged<bool>? onFullArtFilter;
  final ValueChanged<String?>? onSetFilter;
  final ValueChanged<String?>? onArtistFilter;
  final VoidCallback? onClearFilters;

  /// FT-124 : sous 720 px de haut, vignettes 100 × 140.
  static bool compactFor(Size screen) => screen.height < 720;

  /// FT-123 : catégories repliées.
  final Set<ArtCategory> collapsed;

  /// FT-123 : repli d'une catégorie ; `null` : bande d'avant (jetons).
  final ValueChanged<ArtCategory>? onToggleCategory;

  /// FT-123 : clic dans « Déjà appliqués ».
  final ValueChanged<CopyArt>? onApplyArt;

  /// FT-123 : « Aux N » au survol d'un design perso.
  final ValueChanged<Design>? onApplyDesignToAll;

  /// FT-122 : « ‹ Exemplaire k sur N › » ; `null` : pas de navigation.
  final ValueChanged<int>? onStepCopy;

  /// FT-122 : « Appliquer aux N exemplaires ».
  final VoidCallback? onApplyAll;

  /// FT-122 : « Aux N » au survol d'une impression.
  final ValueChanged<ArtworkVariant>? onApplyVariantToAll;

  /// FT-122 : le panneau est ouvert sur un exemplaire d'une carte à
  /// plusieurs exemplaires (plus de compteur ni de « Tout regrouper »).
  bool get _copyMode => onStepCopy != null && _copies > 1;

  int get _copies {
    final ref = preview.openCopyRef;
    return ref == null ? 0 : preview.slotsOf(ref.groupId).length;
  }

  /// Largeur de la navigation « ‹ Exemplaire 3 sur 11 › ».
  static double _copyNavWidth(BuildContext context, int index, int total) {
    final painter = TextPainter(
      text: TextSpan(
        text: '$copyNavPrefix${index + 1}${copyNavSuffix(total)}',
        style: ForgeText.ui(
          ForgeSize.body,
          color: ForgeColors.of(context).fg1,
          weight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + 2 * 28 + 4;
  }

  /// FT-084 : loupe d'une impression (n'applique pas).
  final ValueChanged<CardKey>? onZoomPrinting;

  /// FT-080 : sélecteur « Langue » ; `null` (« Langue préférée ») retire le
  /// suffixe. `null` : pas de sélecteur.
  final ValueChanged<CardLanguage?>? onLanguage;

  /// FT-080 : « Réessayer » du menu des langues.
  final VoidCallback? onRetryLanguages;

  /// FT-077 : tuile « Importer une image » ; `null` : pas de Mes designs.
  final VoidCallback? onImportDesign;

  /// FT-077 : clic sur un design proposé.
  final ValueChanged<Design>? onSelectDesign;

  /// FT-077 : « Revenir à Scryfall » d'un groupe sur un design.
  final VoidCallback? onRevert;

  /// FT-077 : image déposée sur le panneau (desktop).
  final ValueChanged<String>? onDropImage;

  /// La carte ouverte peut recevoir un design : une carte du deck connue,
  /// ou un jeton (FT-113, sans compteur).
  bool get _designable {
    final card = preview.openCard;
    if (card == null || onImportDesign == null || card.identity == null) {
      return false;
    }
    return _splittable || preview.tokens.any((t) => t.key == card.key);
  }

  /// FT-098 (A2) : 344 (la maquette dit 330, où la 3ᵉ ligne sous l'image
  /// déborde) ; FT-123 : 360 (+ 16 pour la ligne de titre des catégories,
  /// vignettes gardées en 136 × 190) ; FT-124 : 404 (+ 44 pour la ligne de
  /// filtres), 354 sous 720 px de haut (vignettes 100 × 140) ; + 42 avec
  /// la note de langue (L2).
  static const double height = 404;
  static const double compactHeight = 354;
  static const double noteHeight = 42;

  /// FT-098 (A2) : la bande, 16 sous l'en-tête, marges 28.
  static const EdgeInsets _stripPadding = EdgeInsets.fromLTRB(28, 16, 28, 0);

  /// FT-123 : la bande en catégories, 4 sous l'en-tête (maquette B).
  static const EdgeInsets _categoriesPadding = EdgeInsets.fromLTRB(
    28,
    4,
    28,
    0,
  );

  /// FT-123 : une carte du deck a sa bande en catégories ; un jeton garde
  /// la bande d'avant jusqu'à FT-125.
  bool get _categoryMode => onToggleCategory != null && _splittable;

  /// Hauteur d'avant FT-123, gardée pour un jeton jusqu'à FT-125 (bande
  /// sans catégories) et pour « Au dos de ».
  static const double tokenHeight = 344;

  /// [screen] : la fenêtre (FT-124 : panneau réduit sous 720 px de haut).
  static double heightOf(PreviewState preview, Size screen) {
    final card = preview.openCard;
    final token = card != null && preview.tokens.any((t) => t.key == card.key);
    final base = token
        ? tokenHeight
        : (compactFor(screen) ? compactHeight : height);
    return base + (noteOf(preview) == null ? 0 : noteHeight);
  }

  /// FT-080 / FT-098 (L2) : l'impression de la carte ouverte n'existe qu'en
  /// anglais sous une langue non anglaise.
  static String? noteOf(PreviewState preview) {
    final card = preview.openCard;
    final language = preview.openLanguage;
    if (card == null ||
        card.design != null ||
        language == null ||
        language == CardLanguage.en ||
        preview.printings != PrintingsLoad.ready ||
        !preview.openOnlyEnglish) {
      return null;
    }
    return fallbackPanelNote(card.code, language);
  }

  /// Largeur gardée au nom avant de compacter le sélecteur « Langue ».
  static const double _minNameWidth = 120;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-065 : compteur « Appliquer à [n] sur N » ; `null` : pas de compteur.
  final ValueChanged<int>? onApplyCount;

  /// FT-065 : « Tout regrouper », affiché si la carte est répartie.
  final VoidCallback? onRegroup;

  /// Une carte du deck (pas un jeton) : elle a un compteur (FT-065).
  bool get _splittable {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        !preview.tokens.any((t) => t.key == card.key);
  }

  /// FT-113 AC-9 : le compteur « Appliquer à » vaut aussi pour un jeton
  /// (sans « Tout regrouper » ni `×n` sur la bande).
  bool get _counted {
    final card = preview.openCard;
    return card != null &&
        onApplyCount != null &&
        (_splittable || preview.tokens.any((t) => t.key == card.key));
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final groups = card == null
        ? const <PreviewCard>[]
        : preview.groupOf(card.groupId);
    final split = groups.length > 1;
    final total = groups.fold(0, (sum, g) => sum + g.qty);
    final meta = switch (preview.printings) {
      PrintingsLoad.loading => 'Chargement des impressions…',
      // FT-099 (M1) : « 2 designs · 4 impressions ».
      PrintingsLoad.ready => designsPrintingsMeta(
        _designable ? preview.designsFor(card!.identity).length : 0,
        variants?.length ?? 0,
      ),
      PrintingsLoad.failed || PrintingsLoad.idle => '',
    };
    final note = noteOf(preview);
    final screen = MediaQuery.sizeOf(context);
    final tileSize = compactFor(screen)
        ? BandTileSize.compact
        : BandTileSize.regular;
    final panel = Container(
      key: ForgeKeys.printingsPanel,
      height: heightOf(preview, screen),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.fg1)),
      ),
      child: Column(
        children: [
          Container(
            key: ForgeKeys.printingsHeader,
            height: 54,
            padding: const EdgeInsets.only(left: 28, right: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.bd)),
            ),
            child: Row(
              spacing: 12,
              children: [
                // Nom, groupe et compteur rétrécissent (ellipse) avant les
                // actions de droite.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // FT-080 : le sélecteur « Langue » complet s'il tient à
                      // côté du compteur et d'un nom lisible, compact sinon.
                      final language =
                          onLanguage != null && preview.openLanguage != null;
                      final copyNav = _copyMode
                          ? _copyNavWidth(
                              context,
                              preview.openCopyRef!.index,
                              _copies,
                            )
                          : 0.0;
                      final counter = _counted && !_copyMode && card!.qty > 1
                          ? _ApplyCounter.widthOf(
                              context,
                              preview.applyTo,
                              card.qty,
                            )
                          : 0.0;
                      // Fixe hors sélecteur : séparateurs (1) et espacements
                      // (12) entre nom, groupe, compteur et sélecteur.
                      final printed =
                          card?.printedName != null &&
                          card?.printedName != card?.name;
                      final children =
                          1 +
                          (printed ? 1 : 0) +
                          (_splittable && split && !_copyMode ? 1 : 0) +
                          (counter > 0 ? 1 : 0) +
                          (copyNav > 0 ? 1 : 0) +
                          1;
                      // + 4 : marge des largeurs mesurées (arrondis, filets
                      // du sélecteur et du compteur).
                      final fixed = counter + copyNav + 12 * (children - 1) + 4;
                      final compact =
                          language &&
                          LanguageSelector.fullWidth(context, preview) +
                                  fixed +
                                  _minNameWidth >
                              box.maxWidth;
                      // Même compact il ne tient pas (en-tête saturé) : pas
                      // de sélecteur plutôt qu'un débordement.
                      final room =
                          !compact ||
                          LanguageSelector.compactWidth(context, preview) +
                                  fixed <=
                              box.maxWidth;
                      return Row(
                        spacing: 12,
                        children: [
                          Flexible(
                            child: Text(
                              card?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.ui(
                                ForgeSize.title,
                                color: c.fg1,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          // FT-079 / FT-098 (L2) : le nom imprimé d'une
                          // carte localisée, à côté du nom anglais.
                          if (card?.printedName case final printed?
                              when printed != card?.name)
                            Flexible(
                              child: Text(
                                printed,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ForgeText.ui(
                                  ForgeSize.body,
                                  color: c.fg3,
                                ),
                              ),
                            ),
                          if (_copyMode)
                            Flexible(
                              flex: 2,
                              child: _CopyNav(
                                index: preview.openCopyRef!.index,
                                total: _copies,
                                onStep: onStepCopy!,
                              ),
                            ),
                          if (_splittable && split && !_copyMode)
                            Flexible(
                              child: Text(
                                groupHeader(card!.code),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ForgeText.ui(
                                  ForgeSize.body,
                                  color: c.fg3,
                                ),
                              ),
                            ),
                          // FT-098 : plus de « 1 exemplaire » ni de
                          // séparateurs.
                          if (_counted && !_copyMode && card!.qty > 1)
                            _ApplyCounter(
                              value: preview.applyTo,
                              total: card.qty,
                              enabled:
                                  preview.printings != PrintingsLoad.failed,
                              onChanged: onApplyCount!,
                            ),
                          if (language && room) ...[
                            // Taille naturelle : le nom et le groupe (Flexible)
                            // cèdent la place d'abord.
                            LanguageSelector(
                              preview: preview,
                              compact: compact,
                              onChanged: onLanguage!,
                              onRetry: onRetryLanguages ?? () {},
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                if (card?.design != null && onRevert != null)
                  Row(
                    spacing: 8,
                    children: [
                      ForgeSecondaryButton(
                        key: ForgeKeys.revertToScryfall,
                        label: GameScope.copyOf(context).revertLabel,
                        icon: ForgeIcons.undo,
                        onPressed: onRevert,
                      ),
                      Text(
                        card!.code,
                        style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                      ),
                    ],
                  ),
                // FT-122 : « Appliquer aux N exemplaires », grisé quand
                // tous portent déjà l'art.
                if (_copyMode)
                  ForgeSecondaryButton(
                    key: ForgeKeys.applyAll,
                    label: applyAllLabel(_copies),
                    onPressed: preview.allCopiesSame(card!.groupId)
                        ? null
                        : onApplyAll,
                  ),
                if (_splittable && split && !_copyMode)
                  Tooltip(
                    message: regroupTooltip(total, card!.code),
                    decoration: BoxDecoration(color: c.tip),
                    textStyle: ForgeText.ui(ForgeSize.caption, color: c.tipFg),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: ForgeSecondaryButton(
                      key: ForgeKeys.regroupButton,
                      label: regroupLabel,
                      icon: ForgeIcons.merge,
                      onPressed: onRegroup,
                    ),
                  ),
                // FT-077 : la place va à « Revenir à Scryfall ». FT-122 : la
                // maquette met le compte dans la ligne de filtres (FT-124),
                // pas dans l'en-tête d'un exemplaire. FT-124 : une fois les
                // impressions chargées, le nombre est dans la ligne de filtres.
                if (card?.design == null &&
                    !_copyMode &&
                    !(_categoryMode &&
                        preview.printings == PrintingsLoad.ready))
                  // FT-099 : la méta « 2 designs · 4 impressions » s'ellipse
                  // au-delà de 240 plutôt que de pousser le compteur.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                    ),
                  ),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.printingsClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: const RoundedRectangleBorder(),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg1),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          if (_categoryMode) _filtersBar(context, variants),
          Expanded(
            child: BandTileSize(
              size: _categoryMode ? tileSize : BandTileSize.regular,
              child: Builder(builder: (context) => _body(context, variants)),
            ),
          ),
          if (note != null)
            Container(
              key: ForgeKeys.printingsNote,
              height: noteHeight,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              alignment: Alignment.centerLeft,
              child: Row(
                spacing: 8,
                children: [
                  Icon(ForgeIcons.alert, size: 16, color: c.wa),
                  Expanded(
                    child: Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    final onDrop = onDropImage;
    if (onDrop == null || !_designable) return panel;
    return DesignDropTarget(
      dropKey: ForgeKeys.printingsDrop,
      onImage: onDrop,
      overlay: (context) => _PanelDropOverlay(cardName: card!.name),
      child: panel,
    );
  }

  Widget _body(BuildContext context, List<ArtworkVariant>? variants) {
    final c = ForgeColors.of(context);
    if (_categoryMode) return _categories(context, variants);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return HorizontalStrip(
          padding: _stripPadding,
          itemCount: 4,
          itemBuilder: (_, _) => const SkeletonTile.printing(),
        );
      case PrintingsLoad.failed:
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(ForgeIcons.alert, size: 16, color: c.fg4),
              Text(
                'Impressions indisponibles',
                style: ForgeText.ui(ForgeSize.body, color: c.fg3),
              ),
              Text('·', style: ForgeText.ui(ForgeSize.body, color: c.fg4)),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onRetry,
                  child: Text(
                    'Réessayer',
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.fg1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case PrintingsLoad.ready:
        final card = preview.openCard;
        final groups = card == null
            ? const <PreviewCard>[]
            : preview.groupOf(card.groupId);
        // Pas de `×n` ni de séparateur pour un exemplaire unique (1G).
        // FT-080 AC-0 : par impression, toutes langues confondues ; deux
        // groupes de langues différentes sur une impression : « ×6 FR ».
        final carriedGroups = <CardKey, List<PreviewCard>>{
          if (_splittable && groups.fold(0, (n, g) => n + g.qty) > 1)
            for (final g in groups) g.variantKey: [],
        };
        for (final g in groups) {
          carriedGroups[g.variantKey]?.add(g);
        }
        final carried = {
          for (final MapEntry(:key, :value) in carriedGroups.entries)
            key: value.fold(0, (n, g) => n + g.qty),
        };
        List<String>? carriedLabels(CardKey key) {
          final on = carriedGroups[key];
          if (on == null || on.length < 2) return null;
          return [for (final g in on) '×${g.qty} ${g.lang.tag}'];
        }

        final current = card?.variantKey;
        // FT-065 : impressions portées d'abord (le groupe ouvert en tête),
        // un séparateur, puis les autres.
        final all = variants ?? const <ArtworkVariant>[];
        // FT-080 : langue du groupe, repères et vignettes de la bande.
        final language = preview.openLanguage;
        // FT-084 : ordre partagé avec la vue grande carte (← →).
        final ordered = PrintingStrip.order(
          all,
          current: current,
          carried: carried.keys.toSet(),
        );
        // FT-077 : « Importer », puis les designs de la carte (plus récent
        // d'abord), un séparateur, puis Scryfall.
        final designs = _designable
            ? preview.designsFor(card!.identity)
            : const <Design>[];
        final lead = <Widget>[
          if (_designable)
            Align(
              alignment: Alignment.topLeft,
              child: BandImportTile(
                boxKey: ForgeKeys.importDesign,
                onTap: onImportDesign!,
              ),
            ),
          for (final d in designs)
            Align(
              alignment: Alignment.topLeft,
              child: BandDesignTile(
                key: ForgeKeys.designTile(d.id),
                design: d,
                thumbnailImage: thumbnailImage,
                selected: card?.design?.id == d.id,
                carried: carried[CardKey('perso-${d.id}')],
                tooltip: card?.design?.id == d.id || _copyMode
                    ? null
                    : applyTooltip(preview.applyTo, total: card!.qty),
                onTap: () => onSelectDesign?.call(d),
              ),
            ),
          if (designs.isNotEmpty)
            Center(
              key: ForgeKeys.designsSeparator,
              child: Container(
                width: 1,
                height: 190,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: c.bd,
              ),
            ),
        ];
        final tip = _counted && !_copyMode && card != null && card.qty > 1
            ? applyTooltip(preview.applyTo, total: card.qty)
            : null;
        final allSame = card != null && preview.allCopiesSame(card.groupId);
        return HorizontalStrip(
          padding: _stripPadding,
          itemCount: lead.length + ordered.length,
          itemBuilder: (context, i) {
            if (i < lead.length) return lead[i];
            final v = ordered[i - lead.length];
            if (v == null) {
              return Center(
                key: ForgeKeys.printingsSeparator,
                child: Container(
                  width: 1,
                  height: 190,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: c.bd,
                ),
              );
            }
            return Align(
              alignment: Alignment.topLeft,
              child: PrintingTile(
                key: ValueKey('printing-${v.key.value}'),
                variant: v,
                thumbnailImage: thumbnailImage,
                carried: carried[v.key],
                carriedLabels: carriedLabels(v.key),
                tooltip: v.key == current ? null : tip,
                language: language == CardLanguage.en ? null : language,
                inLanguage: preview.inLanguage(v),
                shownLanguage: PrintingStrip.shownLanguage(
                  current: v.key == current,
                  cardLanguage: card!.lang.code,
                  inLanguage: preview.inLanguage(v),
                  language: language,
                ),
                onTap: () => onSelect(v),
                // FT-122 : « Aux N » au survol, sauf sur l'art que tous
                // portent déjà.
                applyAllLabel:
                    _copyMode &&
                        onApplyVariantToAll != null &&
                        !(allSame && v.key == current)
                    ? applyAllShort(_copies)
                    : null,
                onApplyAll: onApplyVariantToAll == null
                    ? null
                    : () => onApplyVariantToAll!(v),
                onZoom: onZoomPrinting == null
                    ? null
                    : () => onZoomPrinting!(v.key),
              ),
            );
          },
        );
    }
  }

  /// FT-123 (maquette B, E1, R2, G1, H5) : « Cet exemplaire » et
  /// « Importer une image » (fixes), puis « Designs perso », « Déjà
  /// appliqués », « Impressions » (repliables) ; une catégorie vide
  /// n'apparaît pas. « Impressions » est construite à la demande.
  /// FT-124 : la ligne de filtres (valeurs tirées des impressions de la
  /// carte ; nombre absent pendant le chargement).
  Widget _filtersBar(BuildContext context, List<ArtworkVariant>? variants) {
    final ready = preview.printings == PrintingsLoad.ready;
    final all = ready ? (variants ?? const <ArtworkVariant>[]) : null;
    return ArtFiltersBar(
      options: all == null
          ? const ArtFilterOptions()
          : ArtFilterOptions.of(all),
      filters: preview.filters,
      shown: all == null ? null : preview.filters.apply(all).length,
      total: all?.length,
      illustrator: GameScope.gameOf(context) == GameId.pokemon,
      onFullArt: onFullArtFilter ?? (_) {},
      onSet: onSetFilter ?? (_) {},
      onArtist: onArtistFilter ?? (_) {},
      onClear: onClearFilters ?? () {},
    );
  }

  Widget _categories(BuildContext context, List<ArtworkVariant>? variants) {
    final card = preview.openCard!;
    final copies = _copies;
    final allSame = preview.allCopiesSame(card.groupId);
    ArtworkVariant? variantOf(PreviewCard g) => g.design != null
        ? null
        : variants?.where((v) => v.key == g.printKey).firstOrNull;
    final slivers = <Widget>[];
    var lastCollapsed = false;
    void add(Widget box, {required bool collapsed, double? gap}) {
      final before = gap ?? (lastCollapsed && collapsed ? 1.0 : 16.0);
      if (slivers.isNotEmpty) {
        slivers.add(SliverToBoxAdapter(child: SizedBox(width: before)));
      }
      slivers.add(
        SliverToBoxAdapter(
          child: Align(alignment: Alignment.topLeft, child: box),
        ),
      );
      lastCollapsed = collapsed;
    }

    Widget block(Key key, Widget title, List<Widget> tiles) => Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: categoryTitleHeight - 20),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: tiles,
        ),
      ],
    );

    CategoryTitle title(
      ArtCategory cat,
      String text,
      String count, {
      String? note,
    }) => CategoryTitle(
      title: text,
      count: count,
      note: note,
      toggleKey: ForgeKeys.categoryToggle(cat),
      onToggle: () => onToggleCategory!(cat),
    );

    Widget collapsedStrip(ArtCategory cat, String text, String count) =>
        CollapsedCategory(
          key: ForgeKeys.category(cat),
          title: text,
          count: count,
          toggleKey: ForgeKeys.categoryToggle(cat),
          onToggle: () => onToggleCategory!(cat),
        );

    // Cet exemplaire + Importer une image.
    final own = variantOf(card);
    add(
      block(ForgeKeys.thisCopy, const CategoryTitle(title: categoryThisCopy), [
        if (card.design case final d?)
          BandDesignTile(
            design: d,
            thumbnailImage: thumbnailImage,
            selected: true,
            onTap: () {},
          )
        else
          CopyArtTile(
            group: card,
            variant: own,
            thumbnailImage: thumbnailImage,
            selected: true,
            onZoom: own == null || onZoomPrinting == null
                ? null
                : () => onZoomPrinting!(own.key),
          ),
        if (_designable)
          BandImportTile(
            boxKey: ForgeKeys.importDesign,
            onTap: onImportDesign!,
          ),
      ]),
      collapsed: false,
    );

    // Designs perso.
    final designs = _designable
        ? preview.designsFor(card.identity)
        : const <Design>[];
    if (designs.isNotEmpty) {
      const cat = ArtCategory.designs;
      final count = '${designs.length}';
      if (collapsed.contains(cat)) {
        add(collapsedStrip(cat, categoryDesigns, count), collapsed: true);
      } else {
        add(
          block(ForgeKeys.category(cat), title(cat, categoryDesigns, count), [
            for (final d in designs)
              BandDesignTile(
                key: ForgeKeys.designTile(d.id),
                design: d,
                thumbnailImage: thumbnailImage,
                selected: card.design?.id == d.id,
                onTap: () => onSelectDesign?.call(d),
                applyAllLabel:
                    _copyMode &&
                        onApplyDesignToAll != null &&
                        !(allSame && card.design?.id == d.id)
                    ? applyAllShort(copies)
                    : null,
                onApplyAll: onApplyDesignToAll == null
                    ? null
                    : () => onApplyDesignToAll!(d),
              ),
          ]),
          collapsed: false,
        );
      }
    }

    // Déjà appliqués.
    final applied = preview.appliedArts;
    if (applied.isNotEmpty) {
      const cat = ArtCategory.applied;
      final count = '${applied.length}';
      if (collapsed.contains(cat)) {
        add(collapsedStrip(cat, categoryApplied, count), collapsed: true);
      } else {
        add(
          block(
            ForgeKeys.category(cat),
            title(cat, categoryApplied, count, note: categoryAppliedNote),
            [
              for (final (i, a) in applied.indexed)
                if (preview.groupForArt(card.groupId, a.art) case final g?)
                  CopyArtTile(
                    key: ForgeKeys.appliedArt(i),
                    group: g,
                    variant: variantOf(g),
                    thumbnailImage: thumbnailImage,
                    note: copiesCount(a.qty),
                    onTap: onApplyArt == null ? null : () => onApplyArt!(a.art),
                  ),
            ],
          ),
          collapsed: false,
        );
      }
    }

    // Impressions (FT-124 : filtrées ; absente si le catalogue est vide).
    const cat = ArtCategory.printings;
    final ready = preview.printings == PrintingsLoad.ready;
    final filters = preview.filters;
    if (ready && (variants ?? const []).isEmpty && filters.isEmpty) {
      return HorizontalStrip.slivers(
        padding: _categoriesPadding,
        slivers: slivers,
      );
    }
    final all = ready
        ? filters.apply(variants ?? const <ArtworkVariant>[])
        : const <ArtworkVariant>[];
    final count = ready ? '${all.length}' : '';
    final tileSize = BandTileSize.of(context);
    if (collapsed.contains(cat)) {
      add(collapsedStrip(cat, categoryPrintings, count), collapsed: true);
      return HorizontalStrip.slivers(
        padding: _categoriesPadding,
        slivers: slivers,
      );
    }
    final head = title(
      cat,
      categoryPrintings,
      count,
      note: ready || preview.printings == PrintingsLoad.failed
          ? null
          : categoryLoading,
    );
    final language = preview.openLanguage;
    Widget tile(ArtworkVariant v) => PrintingTile(
      key: ValueKey('printing-${v.key.value}'),
      variant: v,
      thumbnailImage: thumbnailImage,
      language: language == CardLanguage.en ? null : language,
      inLanguage: preview.inLanguage(v),
      shownLanguage: PrintingStrip.shownLanguage(
        current: v.key == card.variantKey,
        cardLanguage: card.lang.code,
        inLanguage: preview.inLanguage(v),
        language: language,
      ),
      onTap: () => onSelect(v),
      applyAllLabel:
          _copyMode &&
              onApplyVariantToAll != null &&
              !(allSame && v.key == card.variantKey)
          ? applyAllShort(copies)
          : null,
      onApplyAll: onApplyVariantToAll == null
          ? null
          : () => onApplyVariantToAll!(v),
      onZoom: onZoomPrinting == null ? null : () => onZoomPrinting!(v.key),
    );
    // Le titre au-dessus des deux premières vignettes ; les suivantes,
    // construites à la demande, gardent sa hauteur au-dessus d'elles.
    final first = switch (preview.printings) {
      PrintingsLoad.ready when all.isEmpty => [
        FiltersEmpty(
          cardName: card.name,
          active: filters.active,
          onClear: onClearFilters ?? () {},
        ),
      ],
      PrintingsLoad.ready => [for (final v in all.take(2)) tile(v)],
      PrintingsLoad.failed => [PrintingsUnavailable(onRetry: onRetry)],
      _ => [
        for (var i = 0; i < 4; i++)
          SkeletonTile.printing(width: tileSize.width, height: tileSize.height),
      ],
    };
    final rest = ready && all.length > 2
        ? all.sublist(2)
        : const <ArtworkVariant>[];
    if (slivers.isNotEmpty) {
      slivers.add(SliverToBoxAdapter(child: SizedBox(width: 16)));
    }
    slivers.add(
      SliverMainAxisGroup(
        key: ForgeKeys.category(cat),
        slivers: [
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.topLeft,
              child: block(const ValueKey('printings-head'), head, first),
            ),
          ),
          SliverList.builder(
            itemCount: rest.length,
            itemBuilder: (context, i) => Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 14,
                  top: categoryTitleHeight,
                ),
                child: tile(rest[i]),
              ),
            ),
          ),
        ],
      ),
    );
    return HorizontalStrip.slivers(
      padding: _categoriesPadding,
      slivers: slivers,
    );
  }
}

/// « ‹ Exemplaire 3 sur 11 › » (FT-122, maquette B, K) : deux boutons de
/// 28, le numéro en gras.
class _CopyNav extends StatelessWidget {
  const _CopyNav({
    required this.index,
    required this.total,
    required this.onStep,
  });

  final int index;
  final int total;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget arrow(Key key, IconData icon, String label, int delta) =>
        SizedBox.square(
          dimension: 28,
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: IconButton(
              key: key,
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                shape: const RoundedRectangleBorder(),
              ),
              icon: Icon(icon, size: 16, color: c.fg1),
              onPressed: () => onStep(delta),
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        arrow(ForgeKeys.copyPrev, ForgeIcons.chevLeft, copyPrevLabel, -1),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: copyNavPrefix,
              children: [
                TextSpan(
                  text: '${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: copyNavSuffix(total)),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(ForgeSize.body, color: c.fg1),
          ),
        ),
        arrow(ForgeKeys.copyNext, ForgeIcons.chevRight, copyNextLabel, 1),
      ],
    );
  }
}

/// Compteur « Appliquer à [− n +] sur N » (FT-065, maquette I) : h 32,
/// cases 30, sans arrondi, bordure `bd` ; − grisé à 1, + grisé à N ; grisé
/// entier hors connexion.
class _ApplyCounter extends StatelessWidget {
  /// Largeur du compteur (textes mesurés, cases de 30) : le panneau en
  /// tient compte pour le sélecteur « Langue » (FT-080).
  static double widthOf(BuildContext context, int value, int total) {
    double text(String t, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: t, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // Couleur sans effet sur la mesure (FT-091 : un token, pas de littéral).
    final ink = ForgeColors.of(context).fg1;
    final digits = text(
      '$value',
      ForgeText.mono(ForgeSize.body, color: ink, weight: FontWeight.w500),
    );
    return text(applyToLabel, ForgeText.ui(ForgeSize.body, color: ink)) +
        8 +
        2 + // bordure
        30 +
        (digits < 30 ? 30 : digits) +
        30 +
        8 +
        text(applyOfLabel(total), ForgeText.ui(ForgeSize.body, color: ink));
  }

  const _ApplyCounter({
    required this.value,
    required this.total,
    required this.enabled,
    required this.onChanged,
  });

  final int value;
  final int total;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget step(Key key, IconData icon, int to, bool active) => SizedBox(
      width: 30,
      height: 30,
      child: IconButton(
        key: key,
        padding: EdgeInsets.zero,
        iconSize: 16,
        style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
        color: c.fg2,
        disabledColor: c.fg2.withValues(alpha: .45),
        icon: Icon(icon),
        onPressed: active ? () => onChanged(to) : null,
      ),
    );
    final counter = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(applyToLabel, style: ForgeText.ui(ForgeSize.body, color: c.fg3)),
        Container(
          height: 32,
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.bd),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              step(
                ForgeKeys.applyMinus,
                ForgeIcons.minus,
                value - 1,
                value > 1,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 30),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.symmetric(vertical: BorderSide(color: c.bd)),
                ),
                child: Text(
                  '$value',
                  style: ForgeText.mono(
                    ForgeSize.body,
                    color: c.fg1,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              step(
                ForgeKeys.applyPlus,
                ForgeIcons.plus,
                value + 1,
                value < total,
              ),
            ],
          ),
        ),
        Text(
          applyOfLabel(total),
          style: ForgeText.ui(ForgeSize.body, color: c.fg3),
        ),
      ],
    );
    return enabled
        ? counter
        : Opacity(opacity: .45, child: IgnorePointer(child: counter));
  }
}

/// Voile du panneau pendant le survol d'un fichier (maquette A1a).
class _PanelDropOverlay extends StatelessWidget {
  const _PanelDropOverlay({required this.cardName});

  final String cardName;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.sf2.withValues(alpha: .96),
        border: Border.all(color: c.fg1, width: 2),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Icon(ForgeIcons.upload, size: 22, color: c.fg1),
          Text(
            dropOnPanelLabel(cardName),
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            dropOnPanelHint,
            style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
          ),
        ],
      ),
    );
  }
}
