import '../../../../../l10n/app_strings.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/card_language.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/print_settings.dart';
import '../../../domain/models/printing.dart';
import '../../../domain/printing_strip.dart';
import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/card_tile.dart' show ThumbnailImage;
import '../../widgets/design_tiles.dart';
import '../../widgets/printing_tile.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/art_category.dart';
import '../../widgets/art_filters_bar.dart';
import '../../widgets/band_tile_size.dart';
import '../../widgets/card_copies_controls.dart' show RemoveFromDeckLink;
import '../../widgets/card_sides_menu.dart';
import '../../widgets/copies_stepper.dart';
import '../../../domain/art_filters.dart';
import '../../../domain/game/game_id.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';
import 'mobile_import_sheet.dart' show MobileSheetHeader;
import 'mpc_sheet_section.dart';
import '../../widgets/mpc_section.dart' show MpcActions;
import '../../widgets/game_scope.dart';
import '../../motion/category_motion.dart';
import '../../motion/copy_shift.dart';

/// Feuille du choix des arts (FT-126, maquette JB à JF2) : haut fixe (nom,
/// rangée des exemplaires, filtres), milieu qui défile (Langue, Cet
/// exemplaire + Importer une image, Designs perso, Déjà appliqués,
/// Impressions en grille de 3), « Appliquer aux N exemplaires » fixe en bas.
/// Le choix est immédiat et ne touche que l'exemplaire ouvert.
class PrintingsSheet extends StatelessWidget {
  const PrintingsSheet({
    super.key,
    required this.preview,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
    required this.onRetry,
    this.collapsed = const {},
    this.onOpenCopy,
    this.onStepCardCopies,
    this.onRemoveCard,
    this.twoSided = TwoSidedPrint.both,
    this.onCardSides,
    this.onApplyAll,
    this.onApplyArt,
    this.onToggleCategory,
    this.onFullArtFilter,
    this.onSetFilter,
    this.onArtistFilter,
    this.onClearFilters,
    this.onImportDesign,
    this.onSelectDesign,
    this.onRevert,
    this.onLanguage,
    this.onRetryLanguages,
    this.mpc,
  });

  /// FT-138 : la section « MPC Autofill », après les impressions.
  final MpcActions? mpc;

  /// FT-080 : ligne « Langue », liste des langues, « Imprimer en anglais » ;
  /// `null` (« Langue préférée ») retire le suffixe.
  final ValueChanged<CardLanguage?>? onLanguage;
  final VoidCallback? onRetryLanguages;

  /// La carte ouverte a une langue réglable (pas un jeton).
  bool get _languageable => onLanguage != null && preview.openLanguage != null;

  /// FT-077 : tuile « Importer », designs proposés, « Revenir à Scryfall ».
  final VoidCallback? onImportDesign;
  final ValueChanged<Design>? onSelectDesign;
  final VoidCallback? onRevert;

  /// La carte ouverte peut recevoir un design : une carte connue ou un
  /// jeton.
  bool get _designable {
    final card = preview.openCard;
    return card != null && onImportDesign != null && card.identity != null;
  }

  final PreviewState preview;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(ArtworkVariant variant) onSelect;
  final VoidCallback onRetry;

  /// FT-126 : catégories repliées (état partagé avec le desktop).
  final Set<ArtCategory> collapsed;
  final void Function(String groupId, int index)? onOpenCopy;

  /// FT-134 : compteur « Exemplaires » et « Retirer du deck » (carte
  /// seulement, QB6 à QB9).
  final void Function(String groupId, int delta)? onStepCardCopies;
  final ValueChanged<String>? onRemoveCard;

  /// FT-139 : le réglage « Cartes à deux côtés » du deck, et le choix de la
  /// carte (DC9, DC10).
  final TwoSidedPrint twoSided;
  final void Function(String groupId, TwoSidedPrint? sides)? onCardSides;

  /// Hauteur d'écran sous laquelle « Côtés à imprimer » défile avec les arts
  /// (FT-139, Q5) : le haut fixe ne leur laisserait presque rien.
  static const double shortScreen = 700;
  final VoidCallback? onApplyAll;
  final ValueChanged<CopyArt>? onApplyArt;
  final ValueChanged<ArtCategory>? onToggleCategory;
  final ValueChanged<bool>? onFullArtFilter;
  final ValueChanged<String?>? onSetFilter;
  final ValueChanged<String?>? onArtistFilter;
  final VoidCallback? onClearFilters;

  /// Haut de la feuille depuis le haut de l'écran (maquette : 143 sur 844).
  static const double top = 143;

  /// Zone du bouton « Appliquer aux N exemplaires » (marges comprises).
  static const double applyBarHeight = 80;

  /// Vignettes de « Cet exemplaire », des designs et des arts déjà appliqués.
  static const Size smallTile = Size(64, 89);

  /// Nombre d'exemplaires de la carte ouverte (0 si aucune).
  int get _copies {
    final card = preview.openCard;
    return card == null ? 0 : preview.copyTotal(card.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.openCard;
    final copies = _copies;
    final screen = MediaQuery.sizeOf(context).height;
    final height = screen - top;
    final short = screen < shortScreen;
    return Container(
      key: MobileKeys.sheet,
      height: height,
      // FT-102 (MB6) : filet haut `fg1`, sans ombre, angles droits.
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.fg1)),
      ),
      child: SafeArea(
        top: false,
        child: _LanguagePane(
          enabled: _languageable,
          list: (close) => _languageList(context, card!, close),
          main: (openList) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MobileSheetHeader(
                title: card?.name ?? '',
                closeKey: MobileKeys.sheetClose,
                onClose: onClose,
              ),
              if (card != null && copies > 1) _copiesRow(context, card),
              if (card != null) ?_stepperRow(context, card),
              if (card != null && !short) ?_sidesRow(context, card),
              if (card?.identity != null) _filters(context),
              Expanded(
                // FT-128 (MA4) : la bande glisse d'un exemplaire à l'autre.
                child: CopyShift(
                  copy: preview.openCopyRef,
                  // FT-128 (MA3) : le repli des catégories, image par image.
                  child: CategoryFolds(
                    // La section MPC n'a pas de repli gardé : elle se
                    // referme avec la carte.
                    collapsed: {
                      ...collapsed,
                      if (!(preview.mpc?.open ?? false)) ArtCategory.mpc,
                    },
                    builder: (context, foldOf) => CustomScrollView(
                      key: MobileKeys.sheetBody,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          sliver: SliverList.list(
                            children: [
                              if (card != null && short)
                                ?_sidesRow(context, card, padded: false),
                              if (card?.printedName case final printed?)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    printed,
                                    style: ForgeText.ui(
                                      ForgeSize.caption,
                                      color: c.fg3,
                                    ),
                                  ),
                                ),
                              // Décision du 2026-12-14 : la langue en tête de la
                              // partie qui défile.
                              if (_languageable)
                                _languageRow(context, openList, padded: false),
                              if (_languageable &&
                                  card!.lang != CardLanguage.en &&
                                  card.lowRes)
                                _lowResInset(context, card, padded: false),
                              if (card != null &&
                                  (card.design != null || card.hasMpc) &&
                                  onRevert != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: MobileSecondaryButton(
                                      key: MobileKeys.revertToScryfall,
                                      label:
                                          '${GameScope.copyOf(context).revertLabel} · '
                                          '${card.code}',
                                      icon: ForgeIcons.undo,
                                      onPressed: onRevert,
                                    ),
                                  ),
                                ),
                              if (card != null)
                                ..._categories(context, card, foldOf),
                            ],
                          ),
                        ),
                        if (card != null)
                          ?_printingsGrid(context, card, foldOf),
                        if (card != null && preview.mpc != null)
                          if (mpc case final actions?)
                            ..._mpcSection(context, actions, foldOf),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                      ],
                    ),
                  ),
                ),
              ),
              if (card != null && copies > 1) _applyBar(context, card),
            ],
          ),
        ),
      ),
    );
  }

  /// FT-134 (QB6, QB7) : « Exemplaires », le compteur de 40 et « Retirer du
  /// deck » de 44, sous la rangée des exemplaires (sous l'en-tête à un
  /// exemplaire) ; rien pour un jeton (Q6).
  Widget? _stepperRow(BuildContext context, PreviewCard card) {
    final onStep = onStepCardCopies;
    final onRemove = onRemoveCard;
    if (onStep == null || onRemove == null) return null;
    if (preview.tokenFor(card.key) != null) return null;
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final groupId = card.groupId;
    final qty = preview.copyTotal(groupId);
    // Filet `bd` en dessous ; au-dessus aussi sous la rangée des
    // exemplaires (QB6) — sous l'en-tête, le sien suffit (QB7).
    return Container(
      key: MobileKeys.sheetCopiesStepperRow,
      decoration: BoxDecoration(
        border: Border(
          top: qty > 1 ? BorderSide(color: c.bd) : BorderSide.none,
          bottom: BorderSide(color: c.bd),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 6, 8),
      // Sous 380 de large (360 × 640), « Exemplaires » laisse sa place
      // (le compteur garde son nom pour les lecteurs d'écran).
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: 10,
          children: [
            // Taille propre : l'espace restant va au lien (un Flexible le
            // partagerait à parts égales et tronquerait « Retirer du deck »).
            if (constraints.maxWidth + 22 >= 380)
              Text(
                s.copiesStepperLabel,
                maxLines: 1,
                style: ForgeText.ui(ForgeSize.body, color: c.fg3),
              ),
            CopiesStepper(
              key: MobileKeys.sheetCopiesStepper,
              minusKey: MobileKeys.sheetCopiesMinus,
              plusKey: MobileKeys.sheetCopiesPlus,
              qty: qty,
              onQty: (next) => onStep(groupId, next - qty),
              touch: true,
              touchSize: 40,
              valuePadding: 12,
              semanticsLabel: s.copiesStepperSemantics(qty),
              minusLabel: s.removeCopyLabel,
              plusLabel: s.addCopyLabel,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: RemoveFromDeckLink(
                  key: MobileKeys.sheetRemoveFromDeck,
                  height: 44,
                  onTap: preview.canRemoveCard(groupId)
                      ? () => onRemove(groupId)
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// FT-139 (DC9) : « Côtés à imprimer » d'une carte à deux côtés, sous la
  /// ligne « Exemplaires » ; la portée dessous.
  Widget? _sidesRow(
    BuildContext context,
    PreviewCard card, {
    bool padded = true,
  }) {
    final onSides = onCardSides;
    if (onSides == null || !card.dfc) return null;
    if (preview.tokenFor(card.key) != null) return null;
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final groupId = card.groupId;
    final qty = preview.copyTotal(groupId);
    return Container(
      key: MobileKeys.sheetSidesRow,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      padding: EdgeInsets.symmetric(horizontal: padded ? 16 : 0, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            spacing: 10,
            children: [
              ExcludeSemantics(
                child: Text(
                  s.sidesToPrintLabel,
                  maxLines: 1,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
              ),
              Expanded(
                // Champ étroit (360 de large) : la forme courte.
                child: LayoutBuilder(
                  builder: (context, constraints) => CardSidesMenu(
                    key: MobileKeys.sheetSides,
                    value: card.sides,
                    deck: twoSided,
                    copies: qty,
                    height: 36,
                    width: constraints.maxWidth,
                    defaultLabel: constraints.maxWidth < 225
                        ? s.sidesPerSettingShort(twoSided)
                        : s.sidesPerSetting(twoSided),
                    onChanged: (value) => onSides(groupId, value),
                  ),
                ),
              ),
            ],
          ),
          ExcludeSemantics(
            child: Text(
              s.sidesScopeSentence(qty),
              style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
            ),
          ),
        ],
      ),
    );
  }

  /// « Exemplaire 8 / 11 · touchez un exemplaire pour le choisir » et la
  /// rangée des vignettes 28 × 39 (maquette JB).
  Widget _copiesRow(BuildContext context, PreviewCard card) {
    final c = ForgeColors.of(context);
    final groupId = card.groupId;
    final slots = preview.slotsOf(groupId);
    final arts = [
      for (final a in slots) preview.groupForArt(groupId, a) ?? card,
    ];
    final total = arts.isEmpty ? _copies : arts.length;
    final ref = preview.openCopyRef;
    final open = ref?.groupId == groupId ? ref!.index : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text.rich(
                key: MobileKeys.sheetCopyLabel,
                TextSpan(
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                  children: [
                    TextSpan(text: AppStrings.of(context).copyNavPrefix),
                    TextSpan(
                      text: '${open + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: ' / $total'),
                  ],
                ),
                semanticsLabel: AppStrings.of(context)
                    .mobileCopyNav(open + 1, total),
              ),
              Flexible(
                child: Text(
                  AppStrings.of(context).mobileCopyHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ),
            ],
          ),
          SingleChildScrollView(
            key: MobileKeys.sheetCopies,
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 4,
              children: [
                for (final (i, art) in arts.indexed)
                  Semantics(
                    button: true,
                    label: AppStrings.of(context).copyTileLabel(card.name, i),
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: MobileKeys.sheetCopy(i),
                      behavior: HitTestBehavior.opaque,
                      onTap: onOpenCopy == null
                          ? null
                          : () => onOpenCopy!(groupId, i),
                      child: Container(
                        width: 28,
                        height: 39,
                        decoration: BoxDecoration(
                          color: c.sf2,
                          border: Border.all(
                            color: i == open ? c.pr : c.bd,
                            width: i == open ? 2 : 1,
                          ),
                        ),
                        child: art.thumbnailUrl == null
                            ? null
                            : Image(
                                image: thumbnailImage(art.thumbnailUrl!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Barre de filtres de FT-124, en version téléphone (nombre dessous).
  Widget _filters(BuildContext context) {
    final all = preview.printings == PrintingsLoad.ready
        ? preview.openVariants
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: ArtFiltersBar(
        compact: true,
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
      ),
    );
  }

  /// En-tête de catégorie (36) : chevron (bas déplié, droite replié), titre
  /// gras, nombre, précision.
  Widget _categoryHead(
    BuildContext context,
    ArtCategory cat,
    String title,
    String count,
    CategoryFold fold, {
    String? note,
    VoidCallback? onTap,
  }) {
    final c = ForgeColors.of(context);
    final folded = fold.folded;
    final toggle = onToggleCategory;
    return Semantics(
      button: true,
      expanded: !folded,
      child: GestureDetector(
        key: MobileKeys.sheetCategory(cat),
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? (toggle == null ? null : () => toggle(cat)),
        child: SizedBox(
          height: 36,
          child: Row(
            spacing: 8,
            children: [
              // FT-128 (MA3) : quart de tour, du bas vers la droite.
              Transform.rotate(
                key: MobileKeys.sheetCategoryChevron(cat),
                angle: fold.moving ? -math.pi / 2 * fold.chevron : 0,
                child: Icon(
                  folded && !fold.moving
                      ? ForgeIcons.chevRight
                      : ForgeIcons.chevDown,
                  size: 16,
                  color: c.fg1,
                ),
              ),
              Text(
                title,
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
              if (count.isNotEmpty)
                Text(
                  count,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              if (note != null)
                Flexible(
                  child: Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _categories(
    BuildContext context,
    PreviewCard card,
    CategoryFold Function(ArtCategory cat) foldOf,
  ) {
    final c = ForgeColors.of(context);
    final variants = preview.openVariants;
    ArtworkVariant? variantOf(PreviewCard g) => g.design != null
        ? null
        : variants?.where((v) => v.key == g.printKey).firstOrNull;
    // FT-128 (MA3) : le contenu se réduit jusqu'à la ligne de titre ; au
    // repos replié, il n'est pas construit.
    Widget section(ArtCategory cat, Widget head, Widget Function()? body) {
      final fold = foldOf(cat);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Divider(height: 1, thickness: 1, color: c.bd),
            const SizedBox(height: 4),
            head,
            if (body != null && fold.showsOpen)
              CategoryFoldBody(
                key: MobileKeys.sheetCategoryBody(cat),
                fold: fold,
                fadeKey: MobileKeys.sheetCategoryTiles(cat),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [const SizedBox(height: 4), body()],
                ),
              ),
          ],
        ),
      );
    }

    final out = <Widget>[];
    // Cet exemplaire + Importer une image (fixes).
    out.add(
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          key: MobileKeys.sheetThisCopy,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              AppStrings.of(context).categoryThisCopy,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                BandTileSize(
                  size: smallTile,
                  child: card.design != null
                      ? BandDesignTile(
                          design: card.design!,
                          thumbnailImage: thumbnailImage,
                          selected: true,
                          onTap: () {},
                        )
                      : CopyArtTile(
                          group: card,
                          variant: variantOf(card),
                          thumbnailImage: thumbnailImage,
                        ),
                ),
                if (_designable)
                  Flexible(
                    child: MobileSecondaryButton(
                      key: MobileKeys.importDesign,
                      label: AppStrings.of(context).importDesignLabel,
                      icon: ForgeIcons.upload,
                      singleLine: true,
                      onPressed: onImportDesign,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    // Designs perso.
    final designs = _designable
        ? preview.designsFor(card.identity)
        : const <Design>[];
    if (designs.isNotEmpty) {
      const cat = ArtCategory.designs;
      out.add(
        section(
          cat,
          _categoryHead(
            context,
            cat,
            AppStrings.of(context).categoryDesigns,
            '${designs.length}',
            foldOf(cat),
          ),
          () => BandTileSize(
            size: smallTile,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final d in designs)
                  BandDesignTile(
                    key: MobileKeys.designTile(d.id),
                    design: d,
                    thumbnailImage: thumbnailImage,
                    selected: card.design?.id == d.id,
                    onTap: () => onSelectDesign?.call(d),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    // Déjà appliqués.
    final applied = preview.appliedArts;
    if (_copies > 1 && applied.isNotEmpty) {
      const cat = ArtCategory.applied;
      out.add(
        section(
          cat,
          _categoryHead(
            context,
            cat,
            AppStrings.of(context).categoryApplied,
            '${applied.length}',
            foldOf(cat),
            note: AppStrings.of(context).categoryAppliedNote,
          ),
          () => BandTileSize(
            size: smallTile,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (i, a) in applied.indexed)
                  if (preview.groupShowing(card.groupId, a.art) case final g?)
                    CopyArtTile(
                      key: MobileKeys.sheetApplied(i),
                      group: g,
                      variant: variantOf(g),
                      thumbnailImage: thumbnailImage,
                      // Spec FT-126 : « ×n » sous la vignette de 64.
                      note: '×${a.qty}',
                      onTap: onApplyArt == null
                          ? null
                          : () => onApplyArt!(a.art),
                    ),
              ],
            ),
          ),
        ),
      );
    }

    // Impressions (filtrées ; absente si le catalogue est vide).
    const cat = ArtCategory.printings;
    final ready = preview.printings == PrintingsLoad.ready;
    final filters = preview.filters;
    if (ready && (variants ?? const []).isEmpty && filters.isEmpty) {
      return out;
    }
    final shown = ready
        ? filters.apply(variants ?? const <ArtworkVariant>[])
        : const <ArtworkVariant>[];
    out.add(
      section(
        cat,
        _categoryHead(
          context,
          cat,
          AppStrings.of(context).categoryPrintings,
          ready ? '${shown.length}' : '',
          foldOf(cat),
        ),
        ready && shown.isNotEmpty
            ? null
            : () => _printings(context, card, shown),
      ),
    );
    return out;
  }

  /// Impressions en grille de 3 (maquette JB : 111 × 155 sur 390).
  Widget _printings(
    BuildContext context,
    PreviewCard card,
    List<ArtworkVariant> shown,
  ) {
    final c = ForgeColors.of(context);
    switch (preview.printings) {
      case PrintingsLoad.loading:
      case PrintingsLoad.idle:
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 2 * _gridGap) / 3;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  AppStrings.of(context).printingsLoadingMeta,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
                Row(
                  spacing: _gridGap,
                  children: [
                    for (var i = 0; i < 3; i++)
                      SkeletonTile.printing(width: width, height: width * 1.4),
                  ],
                ),
              ],
            );
          },
        );
      case PrintingsLoad.failed:
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Icon(ForgeIcons.alert, size: 16, color: c.fg3),
            Text(
              AppStrings.of(context).printingsFailedMeta,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
            Text('·', style: ForgeText.ui(ForgeSize.body, color: c.fg3)),
            GestureDetector(
              key: MobileKeys.sheetRetry,
              onTap: onRetry,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  AppStrings.of(context).retryLabel,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: c.fg1,
                  ),
                ),
              ),
            ),
          ],
        );
      case PrintingsLoad.ready:
        return FiltersEmpty(
          cardName: card.name,
          active: preview.filters.active,
          onClear: onClearFilters ?? () {},
        );
    }
  }

  static const double _gridGap = 12;

  /// Impressions en grille de 3 (maquette JB : 111 × 155 sur 390), rangée
  /// par rangée à la demande (une carte de base en a des centaines) ;
  /// `null` si la catégorie est repliée, absente ou sans vignette.
  /// FT-128 (MA3) : la grille, construite à la demande, s'efface puis sort
  /// (aucune hauteur à réduire derrière elle) ; elle revient en fondu.
  Widget? _printingsGrid(
    BuildContext context,
    PreviewCard card,
    CategoryFold Function(ArtCategory cat) foldOf,
  ) {
    if (preview.printings != PrintingsLoad.ready) return null;
    final fold = foldOf(ArtCategory.printings);
    if (!fold.showsList) return null;
    final shown = preview.filters.apply(
      preview.openVariants ?? const <ArtworkVariant>[],
    );
    if (shown.isEmpty) return null;
    final language = preview.openLanguage;
    final rows = (shown.length + 2) ~/ 3;
    final grid = SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.crossAxisExtent - 2 * _gridGap) / 3;
          return BandTileSize(
            size: Size(width, width * 1.4),
            child: SliverList.builder(
              itemCount: rows,
              itemBuilder: (context, r) => Padding(
                padding: EdgeInsets.only(top: r == 0 ? 0 : 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _gridGap,
                  children: [
                    for (final v in shown.skip(r * 3).take(3))
                      SizedBox(
                        width: width,
                        child: PrintingTile(
                          key: MobileKeys.variantTile(v.key),
                          variant: v,
                          thumbnailImage: thumbnailImage,
                          language: language == CardLanguage.en
                              ? null
                              : language,
                          inLanguage: preview.inLanguage(v),
                          shownLanguage: PrintingStrip.shownLanguage(
                            current: v.key == card.variantKey,
                            cardLanguage: card.lang.code,
                            inLanguage: preview.inLanguage(v),
                            language: language,
                          ),
                          onTap: () => onSelect(v),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    return SliverOpacity(
      key: MobileKeys.sheetGridFade,
      opacity: fold.tilesOpacity,
      sliver: grid,
    );
  }

  /// FT-138 (MP13 à MP15) : « MPC Autofill », sous les impressions, même
  /// quand la carte n'en a pas.
  List<Widget> _mpcSection(
    BuildContext context,
    MpcActions actions,
    CategoryFold Function(ArtCategory cat) foldOf,
  ) {
    const cat = ArtCategory.mpc;
    final fold = foldOf(cat);
    final strings = AppStrings.of(context);
    final ready = preview.mpc!.load == MpcLoad.ready;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        sliver: SliverToBoxAdapter(
          child: MpcSheetBody(
            preview: preview,
            actions: actions,
            fold: fold,
            head: _categoryHead(
              context,
              cat,
              strings.mpcTitle,
              ready && !fold.folded
                  ? strings.mpcNumber(preview.mpcShown.length)
                  : '',
              fold,
              note: fold.folded ? strings.mpcSubtitle : null,
              onTap: actions.onToggle,
            ),
          ),
        ),
      ),
      ?mpcSheetGrid(
        preview: preview,
        actions: actions,
        thumbnailImage: thumbnailImage,
        fold: fold,
        gap: _gridGap,
      ),
    ];
  }

  /// « Appliquer aux N exemplaires », fixe en bas (maquette JB) ; désactivé
  /// si tous portent déjà l'art de l'exemplaire ouvert.
  Widget _applyBar(BuildContext context, PreviewCard card) {
    final c = ForgeColors.of(context);
    final same = preview.allCopiesSame(card.groupId);
    return Container(
      height: applyBarHeight,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      child: MobileSecondaryButton(
        key: MobileKeys.sheetApplyAll,
        label: AppStrings.of(context).applyAllLabel(_copies),
        height: 48,
        onPressed: same || onApplyAll == null ? null : onApplyAll,
      ),
    );
  }

  /// Ligne « Langue » (FT-102, MB9) : « Langue » `body` `fg3`, puis un
  /// champ 44 « Français (préférée) » + chevron, qui ouvre la liste ;
  /// langue unique : grisée, inerte.
  Widget _languageRow(
    BuildContext context,
    VoidCallback openList, {
    bool padded = true,
  }) {
    final c = ForgeColors.of(context);
    final only = preview.openOnlyEnglish;
    final lang = only ? CardLanguage.en : preview.openLanguage!;
    return Padding(
      padding: EdgeInsets.fromLTRB(padded ? 16 : 0, 12, padded ? 16 : 0, 0),
      child: Opacity(
        opacity: only ? .5 : 1,
        child: Row(
          spacing: 10,
          children: [
            Text(
              AppStrings.of(context).languageSelectorLabel,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
            Expanded(
              child: InkWell(
                key: MobileKeys.sheetLanguage,
                onTap: only ? null : openList,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  decoration: BoxDecoration(
                    color: c.bg,
                    border: Border.all(color: c.bd),
                  ),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.of(context).languageFieldLabel(
                            lang,
                            only: only,
                            preferred: !preview.openLanguageChosen,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                        ),
                      ),
                      if (!only)
                        Icon(ForgeIcons.chevDown, size: 16, color: c.fg3),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Encart basse définition (FT-102, MB9) : fond `sf2`, filet gauche 3
  /// `wa`, alerte + texte, puis « Imprimer en anglais » secondaire 44.
  Widget _lowResInset(
    BuildContext context,
    PreviewCard card, {
    bool padded = true,
  }) {
    final c = ForgeColors.of(context);
    return Container(
      margin: EdgeInsets.fromLTRB(padded ? 16 : 0, 12, padded ? 16 : 0, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border(left: BorderSide(color: c.wa, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(ForgeIcons.alert, size: 16, color: c.wa),
              ),
              Expanded(
                child: Text(
                  AppStrings.of(context)
                      .lowResMobileInset(card.lang, card.code),
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: c.fg1,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          MobileSecondaryButton(
            key: MobileKeys.printInEnglish,
            label: AppStrings.of(context).printInEnglishLabel,
            onPressed: () => onLanguage!(CardLanguage.en),
          ),
        ],
      ),
    );
  }

  /// Liste des langues (maquette G3b) : retour, « Langue préférée (…) »,
  /// « Langues de MOC 211 », une ligne par langue.
  Widget _languageList(
    BuildContext context,
    PreviewCard card,
    VoidCallback close,
  ) {
    final c = ForgeColors.of(context);
    final langs = preview.openPrintLanguages;
    final preferred = preview.preferredLanguage;
    void pick(CardLanguage? l) {
      onLanguage!(l);
      close();
    }

    Widget lowChip() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: c.wabg),
      child: Text(
        AppStrings.of(context).lowResMobileLabel,
        style: ForgeText.ui(ForgeSize.caption, color: c.wa),
      ),
    );
    Widget check(bool on) => SizedBox(
      width: 22,
      child: on ? Icon(ForgeIcons.check, size: 20, color: c.fg1) : null,
    );
    Widget row({
      required Key key,
      required List<Widget> children,
      required VoidCallback onTap,
    }) => InkWell(
      key: key,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        child: Row(spacing: 10, children: children),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  key: MobileKeys.sheetLanguageBack,
                  padding: EdgeInsets.zero,
                  icon: Icon(Icons.chevron_left, size: 26, color: c.fg1),
                  onPressed: close,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.of(context).languageSelectorLabel,
                      style: ForgeText.ui(
                        ForgeSize.title,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${card.name} · ${card.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        row(
          key: MobileKeys.sheetLanguagePreferred,
          onTap: () => pick(null),
          children: [
            Icon(ForgeIcons.undo, size: 16, color: c.fg3),
            Flexible(
              child: Text(
                AppStrings.of(context).preferredLanguageLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ),
            Flexible(
              child: Text(
                AppStrings.of(context).preferredLanguageHint(preferred),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg4),
              ),
            ),
            const Spacer(),
            check(!preview.openLanguageChosen),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Text(
            AppStrings.of(context).printLanguagesCaption(card.code),
            style: ForgeText.ui(
              ForgeSize.caption,
              color: c.fg4,
              weight: FontWeight.w700,
            ),
          ),
        ),
        if (preview.openLanguagesFailed)
          row(
            key: MobileKeys.sheetLanguagesRetry,
            onTap: onRetryLanguages ?? () {},
            children: [
              Flexible(
                child: Text(
                  AppStrings.of(context).languagesFailed,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                ),
              ),
              Text('·', style: ForgeText.ui(ForgeSize.body, color: c.fg4)),
              Text(
                AppStrings.of(context).languagesRetryLabel,
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ],
          )
        else if (langs == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Text(
              AppStrings.of(context).languagesLoading,
              style: ForgeText.ui(ForgeSize.body, color: c.fg4),
            ),
          )
        else
          for (final l in langs)
            row(
              key: MobileKeys.sheetLanguageOption(l.language),
              onTap: () => pick(l.language),
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    l.language.tag,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg2),
                  ),
                ),
                Expanded(
                  child: Text(
                    AppStrings.of(context).cardLanguageLabel(l.language),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                  ),
                ),
                if (l.lowRes) lowChip(),
                check(card.explicitLang == l.language),
              ],
            ),
        const SizedBox(height: 12),
      ],
    );
  }

  /// Rangée « Appliquer à [− n +] sur N » (boutons 44, maquette H1), ou
  /// « 1 exemplaire » ; « Tout regrouper » dessous si la carte est répartie.
}

/// Bascule la feuille entre son contenu et la liste des langues (FT-080,
/// maquette G3b) ; la liste se referme si la langue n'est plus réglable.
class _LanguagePane extends StatefulWidget {
  const _LanguagePane({
    required this.enabled,
    required this.main,
    required this.list,
  });

  final bool enabled;
  final Widget Function(VoidCallback openList) main;
  final Widget Function(VoidCallback close) list;

  @override
  State<_LanguagePane> createState() => _LanguagePaneState();
}

class _LanguagePaneState extends State<_LanguagePane> {
  bool _list = false;

  @override
  Widget build(BuildContext context) {
    if (_list && widget.enabled) {
      return widget.list(() => setState(() => _list = false));
    }
    return widget.main(() => setState(() => _list = true));
  }
}
