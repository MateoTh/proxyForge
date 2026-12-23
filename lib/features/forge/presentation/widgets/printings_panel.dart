import '../../../../l10n/app_strings_fr.dart';
import '../../../../l10n/app_strings.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/art_filters.dart';
import '../../domain/game/game_id.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/design.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/models/printing.dart';
import '../../domain/printing_strip.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../motion/category_motion.dart';
import '../motion/copy_shift.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'art_category.dart';
import 'art_filters_bar.dart';
import 'band_tile_size.dart';
import 'design_tiles.dart';
import 'forge_buttons.dart';
import 'horizontal_strip.dart';
import 'mpc_section.dart';
import 'language_selector.dart';
import 'printing_tile.dart';
import 'skeleton.dart';
import 'game_scope.dart';
import 'card_copies_controls.dart';
import 'card_sides_menu.dart';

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
    this.onImportDesign,
    this.onSelectDesign,
    this.onRevert,
    this.onDropImage,
    this.onLanguage,
    this.onRetryLanguages,
    this.onZoomPrinting,
    this.onZoomCard,
    this.onStepCopy,
    this.onStepCardCopies,
    this.onRemoveCard,
    this.twoSided = TwoSidedPrint.both,
    this.onCardSides,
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
    this.mpc,
  });

  /// FT-138 : gestes de la section « MPC Autofill ».
  final MpcActions? mpc;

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

  /// FT-134 : « + » / « − » du compteur « Exemplaires » et « Retirer du
  /// deck » (carte seulement).
  final void Function(String groupId, int delta)? onStepCardCopies;
  final ValueChanged<String>? onRemoveCard;

  /// FT-139 : le réglage « Cartes à deux côtés » du deck, et le choix de la
  /// carte ouverte (`null` : « Selon le réglage »).
  final TwoSidedPrint twoSided;
  final void Function(String groupId, TwoSidedPrint? sides)? onCardSides;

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
        text:
            '${AppStrings.of(context).copyNavPrefix}${index + 1}${AppStrings.of(context).copyNavSuffix(total)}',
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

  /// FT-138 : loupe de « Cet exemplaire » quand il porte une image MPC, qui
  /// n'est pas une impression.
  final ValueChanged<CardKey>? onZoomCard;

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
    return true;
  }

  /// FT-098 (A2) : 344 (la maquette dit 330, où la 3ᵉ ligne sous l'image
  /// déborde) ; FT-123 : 360 (+ 16 pour la ligne de titre des catégories,
  /// vignettes gardées en 136 × 190) ; FT-124 : 404 (+ 44 pour la ligne de
  /// filtres), 354 sous 720 px de haut (vignettes 100 × 140) ; + 42 avec
  /// la note de langue (L2).
  static const double height = 404;
  static const double compactHeight = 354;
  static const double noteHeight = 42;

  /// FT-138 : la ligne de filtres de la section MPC Autofill dépliée.
  static const double mpcHeight = 40;

  /// FT-123 : la bande en catégories, 4 sous l'en-tête (maquette B).
  static const EdgeInsets _categoriesPadding = EdgeInsets.fromLTRB(
    28,
    4,
    28,
    0,
  );

  /// FT-123 : la bande en catégories ; FT-125 : un jeton aussi.
  bool get _categoryMode => onToggleCategory != null && preview.open != null;

  /// Hauteur d'avant FT-123, gardée pour « Au dos de » (FT-125).
  static const double tokenHeight = 344;

  /// [screen] : la fenêtre (FT-124 : panneau réduit sous 720 px de haut).
  static double heightOf(PreviewState preview, Size screen) {
    // FT-125 : un jeton comme une carte.
    final base = compactFor(screen) ? compactHeight : height;
    return base +
        (noteOf(preview) == null ? 0 : noteHeight) +
        ((preview.mpc?.open ?? false) ? mpcHeight : 0);
  }

  /// FT-080 / FT-098 (L2) : l'impression de la carte ouverte n'existe qu'en
  /// anglais sous une langue non anglaise.
  /// [strings] : la langue de la note (la hauteur ne lit que sa présence).
  static String? noteOf(
    PreviewState preview, [
    AppStrings strings = const AppStringsFr(),
  ]) {
    final card = preview.openCard;
    final language = preview.openLanguage;
    if (card == null ||
        card.design != null ||
        card.isFullyMpc ||
        language == null ||
        language == CardLanguage.en ||
        preview.printings != PrintingsLoad.ready ||
        !preview.openOnlyEnglish) {
      return null;
    }
    return strings.fallbackPanelNote(card.code, language);
  }

  /// Largeur gardée au nom avant de compacter le sélecteur « Langue ».
  static const double _minNameWidth = 120;

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final variants = preview.openVariants;
    final meta = switch (preview.printings) {
      PrintingsLoad.loading => AppStrings.of(context).printingsLoadingMeta,
      // FT-099 (M1) : « 2 designs · 4 impressions ».
      PrintingsLoad.ready => AppStrings.of(context).designsPrintingsMeta(
        _designable ? preview.designsFor(card!.identity).length : 0,
        variants?.length ?? 0,
      ),
      PrintingsLoad.failed || PrintingsLoad.idle => '',
    };
    final note = noteOf(preview, AppStrings.of(context));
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
                      // FT-125 : plus de compteur « Appliquer à n sur N ».
                      const counter = 0.0;
                      // Fixe hors sélecteur : séparateurs (1) et espacements
                      // (12) entre nom, groupe, compteur et sélecteur.
                      final printed =
                          card?.printedName != null &&
                          card?.printedName != card?.name;
                      final children =
                          1 +
                          (printed ? 1 : 0) +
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
                          // FT-098 : plus de « 1 exemplaire » ni de
                          // séparateurs.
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
                if ((card?.design != null || (card?.hasMpc ?? false)) &&
                    onRevert != null)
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
                    label: AppStrings.of(context).applyAllLabel(_copies),
                    onPressed: preview.allCopiesSame(card!.groupId)
                        ? null
                        : onApplyAll,
                  ),
                // FT-077 : la place va à « Revenir à Scryfall ». FT-122 : la
                // maquette met le compte dans la ligne de filtres (FT-124),
                // pas dans l'en-tête d'un exemplaire. FT-124 : une fois les
                // impressions chargées, le nombre est dans la ligne de filtres.
                if (card?.design == null &&
                    !(card?.hasMpc ?? false) &&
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
              // FT-128 (MA4) : la bande glisse d'un exemplaire à l'autre.
              child: CopyShift(
                copy: preview.openCopyRef,
                child: Builder(builder: (context) => _body(context, variants)),
              ),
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

  /// FT-125 : la bande en catégories pour une carte comme pour un jeton
  /// (l'ancienne bande est retirée).
  /// FT-128 (MA3) : le repli des catégories, image par image.
  Widget _body(BuildContext context, List<ArtworkVariant>? variants) =>
      _categoryMode
      ? CategoryFolds(
          collapsed: {
            ...collapsed,
            // FT-138 : son repli ne se retient pas d'une carte à l'autre.
            if (!(preview.mpc?.open ?? false)) ArtCategory.mpc,
          },
          builder: (context, fold) => _categories(context, variants, fold),
        )
      : const SizedBox.shrink();

  /// FT-123 (maquette B, E1, R2, G1, H5) : « Cet exemplaire » et
  /// « Importer une image » (fixes), puis « Designs perso », « Déjà
  /// appliqués », « Impressions » (repliables) ; une catégorie vide
  /// n'apparaît pas. « Impressions » est construite à la demande.
  /// FT-124 : la ligne de filtres (valeurs tirées des impressions de la
  /// carte ; nombre absent pendant le chargement).
  Widget _filtersBar(BuildContext context, List<ArtworkVariant>? variants) {
    final ready = preview.printings == PrintingsLoad.ready;
    final all = ready ? (variants ?? const <ArtworkVariant>[]) : null;
    final options = all == null
        ? const ArtFilterOptions()
        : ArtFilterOptions.of(all);
    return ArtFiltersBar(
      options: options,
      filters: preview.filters,
      shown: all == null ? null : preview.filters.apply(all).length,
      total: all?.length,
      illustrator: GameScope.gameOf(context) == GameId.pokemon,
      onFullArt: onFullArtFilter ?? (_) {},
      onSet: onSetFilter ?? (_) {},
      onArtist: onArtistFilter ?? (_) {},
      onClear: onClearFilters ?? () {},
      // FT-139 (Q4) : avec « Pleine illustration », la ligne a trois filtres.
      trailing: _copiesControls(
        crowded:
            options.fullArt &&
            options.sets.isNotEmpty &&
            options.artists.isNotEmpty,
      ),
    );
  }

  /// FT-134 (QB1 à QB4) : « Exemplaires », compteur et « Retirer du deck »
  /// pour une carte ouverte ; rien pour un jeton (Q6). FT-139 (DC1) : avant
  /// eux, « Côtés à imprimer » d'une carte à deux côtés.
  Widget Function(double rowWidth)? _copiesControls({required bool crowded}) {
    final card = preview.openCard;
    final onStep = onStepCardCopies;
    final onRemove = onRemoveCard;
    if (card == null || onStep == null || onRemove == null) return null;
    if (preview.tokenFor(card.key) != null) return null;
    final groupId = card.groupId;
    final qty = preview.copyTotal(groupId);
    final onSides = onCardSides;
    final sides = card.dfc && onSides != null;
    final tight = sides && crowded;
    Widget copies(double rowWidth) => CardCopiesControls(
      qty: qty,
      onStep: (delta) => onStep(groupId, delta),
      onRemove: preview.canRemoveCard(groupId) ? () => onRemove(groupId) : null,
      rowWidth: rowWidth,
      labelFrom: tight
          ? CardSidesForm.crowdedLabelMinWidth
          : CardCopiesControls.labelMinWidth,
      linkFrom: tight
          ? CardSidesForm.crowdedLinkMinWidth
          : CardCopiesControls.linkMinWidth,
    );
    if (!sides) return copies;
    return (rowWidth) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        CardSidesControl(
          value: card.sides,
          deck: twoSided,
          copies: qty,
          form: CardSidesForm.of(rowWidth, crowded: crowded),
          onChanged: (value) => onSides(groupId, value),
        ),
        copies(rowWidth),
      ],
    );
  }

  Widget _categories(
    BuildContext context,
    List<ArtworkVariant>? variants,
    CategoryFold Function(ArtCategory cat) foldOf,
  ) {
    final card = preview.openCard!;
    final copies = _copies;
    final allSame = preview.allCopiesSameArt(card.groupId);
    ArtworkVariant? variantOf(PreviewCard g) => g.design != null || g.hasMpc
        ? null
        : variants?.where((v) => v.key == g.printKey).firstOrNull;
    final slivers = <Widget>[];
    // FT-128 (MA3) : part repliée de la boîte précédente ; deux bandes
    // repliées voisines se touchent (1), l'écart suit la largeur.
    var lastFolded = 0.0;
    void add(Widget box, {required double folded}) {
      final before = 16.0 - 15 * math.min(lastFolded, folded);
      if (slivers.isNotEmpty) {
        slivers.add(SliverToBoxAdapter(child: SizedBox(width: before)));
      }
      slivers.add(
        SliverToBoxAdapter(
          child: Align(alignment: Alignment.topLeft, child: box),
        ),
      );
      lastFolded = folded;
    }

    /// [fold] : le titre s'efface quand la bande repliée apparaît, les
    /// vignettes selon le repli (FT-128, MA3).
    Widget block(
      Key key,
      Widget title,
      List<Widget> tiles, {
      CategoryFold? fold,
      Key? tilesKey,
    }) => Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(opacity: fold == null ? 1 : 1 - fold.strip, child: title),
        const SizedBox(height: categoryTitleHeight - 20),
        Opacity(
          key: tilesKey,
          opacity: fold?.tilesOpacity ?? 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: tiles,
          ),
        ),
      ],
    );

    /// [inList] : « Impressions » dans sa liste (le chevron pivote dans la
    /// ligne de titre) ; sinon, pendant le repli, il est dessiné par-dessus
    /// par [CategoryFoldBox].
    CategoryTitle title(
      ArtCategory cat,
      String text,
      String count, {
      String? note,
      bool inList = false,
    }) {
      final fold = foldOf(cat);
      return CategoryTitle(
        title: text,
        count: count,
        note: note,
        toggleKey: ForgeKeys.categoryToggle(cat),
        onToggle: () => onToggleCategory!(cat),
        showChevron: !fold.moving || inList,
        chevronTurns: inList && fold.moving ? fold.chevron / 2 : 0,
        chevronKey: inList && fold.moving
            ? ForgeKeys.categoryChevron(cat)
            : null,
      );
    }

    void toggle(ArtCategory cat) =>
        cat == ArtCategory.mpc ? mpc!.onToggle() : onToggleCategory!(cat);

    Widget collapsedStrip(
      ArtCategory cat,
      String text,
      String count,
      String? subtitle,
    ) => CollapsedCategory(
      key: ForgeKeys.category(cat),
      title: text,
      subtitle: subtitle,
      count: count,
      toggleKey: ForgeKeys.categoryToggle(cat),
      onToggle: () => toggle(cat),
      showChevron: !foldOf(cat).moving,
    );

    /// Une catégorie repliable posée en boîte : dépliée, repliée, ou entre
    /// les deux (FT-128, MA3).
    void addFold(
      ArtCategory cat,
      String text,
      String count,
      Widget Function(CategoryFold fold) open, {
      String? subtitle,
    }) {
      final fold = foldOf(cat);
      add(
        CategoryFoldBox(
          key: ForgeKeys.categoryFold(cat),
          fold: fold,
          stripFadeKey: ForgeKeys.categoryStrip(cat),
          chevronKey: ForgeKeys.categoryChevron(cat),
          open: () => open(fold),
          stripWidth: subtitle == null
              ? CollapsedCategory.width
              : CollapsedCategory.wideWidth,
          strip: () => collapsedStrip(cat, text, count, subtitle),
        ),
        folded: fold.size,
      );
    }

    // Cet exemplaire + Importer une image.
    final own = variantOf(card);
    add(
      block(
        ForgeKeys.thisCopy,
        CategoryTitle(title: AppStrings.of(context).categoryThisCopy),
        [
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
              onZoom: switch ((onZoomCard, onZoomPrinting)) {
                (final zoom?, _) when card.hasMpc => () => zoom(card.key),
                (_, final zoom?) when own != null && !card.hasMpc => () => zoom(
                  own.key,
                ),
                _ => null,
              },
            ),
          if (_designable)
            BandImportTile(
              boxKey: ForgeKeys.importDesign,
              onTap: onImportDesign!,
            ),
        ],
      ),
      folded: 0,
    );

    // Designs perso.
    final designs = _designable
        ? preview.designsFor(card.identity)
        : const <Design>[];
    if (designs.isNotEmpty) {
      const cat = ArtCategory.designs;
      final count = '${designs.length}';
      addFold(
        cat,
        AppStrings.of(context).categoryDesigns,
        count,
        (fold) => block(
          ForgeKeys.category(cat),
          title(cat, AppStrings.of(context).categoryDesigns, count),
          fold: fold,
          tilesKey: ForgeKeys.categoryTiles(cat),
          [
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
                    ? AppStrings.of(context).applyAllShort(copies)
                    : null,
                onApplyAll: onApplyDesignToAll == null
                    ? null
                    : () => onApplyDesignToAll!(d),
              ),
          ],
        ),
      );
    }

    // Déjà appliqués.
    final applied = preview.appliedArts;
    if (applied.isNotEmpty) {
      const cat = ArtCategory.applied;
      final count = '${applied.length}';
      addFold(
        cat,
        AppStrings.of(context).categoryApplied,
        count,
        (fold) => block(
          ForgeKeys.category(cat),
          title(
            cat,
            AppStrings.of(context).categoryApplied,
            count,
            note: AppStrings.of(context).categoryAppliedNote,
          ),
          fold: fold,
          tilesKey: ForgeKeys.categoryTiles(cat),
          [
            for (final (i, a) in applied.indexed)
              if (preview.groupShowing(card.groupId, a.art) case final g?)
                CopyArtTile(
                  key: ForgeKeys.appliedArt(i),
                  group: g,
                  variant: variantOf(g),
                  thumbnailImage: thumbnailImage,
                  note: AppStrings.of(context).copiesCount(a.qty),
                  onTap: onApplyArt == null ? null : () => onApplyArt!(a.art),
                ),
          ],
        ),
      );
    }

    /// FT-138 : la bande, « MPC Autofill » en dernier ; absente sans
    /// catalogue (autre jeu, web, version de store).
    Widget strip() {
      final actions = mpc;
      if (preview.mpc != null && actions != null) {
        final fold = foldOf(ArtCategory.mpc);
        final strings = AppStrings.of(context);
        if (fold.showsList) {
          slivers
            ..add(const SliverToBoxAdapter(child: SizedBox(width: 16)))
            ..add(
              MpcSectionSliver(
                key: ForgeKeys.category(ArtCategory.mpc),
                preview: preview,
                thumbnailImage: thumbnailImage,
                actions: actions,
                fold: fold,
                inset: _categoriesPadding.left,
                applyAllLabel: _copyMode ? strings.applyAllShort(copies) : null,
              ),
            );
        } else {
          addFold(
            ArtCategory.mpc,
            strings.mpcTitle,
            '',
            subtitle: strings.mpcSubtitle,
            (fold) => MpcHeader(
              preview: preview,
              actions: actions,
              fold: fold,
              inBox: true,
            ),
          );
        }
      }
      return HorizontalStrip.slivers(
        key: ForgeKeys.mpcStrip,
        padding: _categoriesPadding,
        slivers: slivers,
      );
    }

    // Impressions (FT-124 : filtrées ; absente si le catalogue est vide).
    const cat = ArtCategory.printings;
    final ready = preview.printings == PrintingsLoad.ready;
    final filters = preview.filters;
    if (ready && (variants ?? const []).isEmpty && filters.isEmpty) {
      return strip();
    }
    final all = ready
        ? filters.apply(variants ?? const <ArtworkVariant>[])
        : const <ArtworkVariant>[];
    final count = ready ? '${all.length}' : '';
    final tileSize = BandTileSize.of(context);
    final note = ready || preview.printings == PrintingsLoad.failed
        ? null
        : AppStrings.of(context).categoryLoading;
    // FT-128 (MA3) : la liste (construite à la demande) tant que ses
    // vignettes se voient ; ensuite, sa ligne de titre seule se replie en
    // boîte, comme les autres catégories.
    final fold = foldOf(cat);
    if (!fold.showsList) {
      addFold(
        cat,
        AppStrings.of(context).categoryPrintings,
        count,
        (fold) => block(
          const ValueKey('printings-head'),
          title(
            cat,
            AppStrings.of(context).categoryPrintings,
            count,
            note: note,
          ),
          fold: fold,
          const [],
        ),
      );
      return strip();
    }
    final head = title(
      cat,
      AppStrings.of(context).categoryPrintings,
      count,
      note: note,
      inList: true,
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
          ? AppStrings.of(context).applyAllShort(copies)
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
              child: block(
                const ValueKey('printings-head'),
                head,
                first,
                fold: fold,
                tilesKey: ForgeKeys.categoryTiles(cat),
              ),
            ),
          ),
          SliverOpacity(
            opacity: fold.tilesOpacity,
            sliver: SliverList.builder(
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
          ),
        ],
      ),
    );
    lastFolded = 0;
    return strip();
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
        arrow(
          ForgeKeys.copyPrev,
          ForgeIcons.chevLeft,
          AppStrings.of(context).copyPrevLabel,
          -1,
        ),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: AppStrings.of(context).copyNavPrefix,
              children: [
                TextSpan(
                  text: '${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: AppStrings.of(context).copyNavSuffix(total)),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(ForgeSize.body, color: c.fg1),
          ),
        ),
        arrow(
          ForgeKeys.copyNext,
          ForgeIcons.chevRight,
          AppStrings.of(context).copyNextLabel,
          1,
        ),
      ],
    );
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
            AppStrings.of(context).dropOnPanelLabel(cardName),
            style: ForgeText.ui(
              ForgeSize.body,
              color: c.fg1,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            AppStrings.of(context).dropOnPanelHint,
            style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
          ),
        ],
      ),
    );
  }
}
