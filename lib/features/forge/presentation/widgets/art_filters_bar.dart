import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/art_filters.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'filter_controls.dart';
import 'forge_buttons.dart';

/// FT-124 : la ligne de filtres de « Impressions » (maquette F1 à F6) —
/// « Pleine illustration », « Extension », « Artiste » / « Illustrateur »,
/// « Tout retirer », nombre de résultats.
class ArtFiltersBar extends StatefulWidget {
  const ArtFiltersBar({
    super.key,
    required this.options,
    required this.filters,
    required this.shown,
    required this.total,
    required this.illustrator,
    required this.onFullArt,
    required this.onSet,
    required this.onArtist,
    required this.onClear,
    this.compact = false,
    this.trailing,
  });

  /// FT-134 : au bout de la ligne, après le nombre d'impressions (desktop
  /// seulement) — « Exemplaires », compteur, « Retirer du deck » ; reçoit la
  /// largeur de la ligne (fenêtre étroite, Q7).
  final Widget Function(double rowWidth)? trailing;

  static const double height = 44;

  /// FT-126 : version téléphone (maquette JB) — marges de 16, sans icône,
  /// le nombre d'impressions sur une ligne sous les filtres.
  final bool compact;

  final ArtFilterOptions options;
  final ArtFilters filters;

  /// Impressions affichées et impressions de la carte ; `null` pendant le
  /// chargement.
  final int? shown;
  final int? total;

  /// Pokémon : « Illustrateur ».
  final bool illustrator;

  final ValueChanged<bool> onFullArt;
  final ValueChanged<String?> onSet;
  final ValueChanged<String?> onArtist;
  final VoidCallback onClear;

  @override
  State<ArtFiltersBar> createState() => _ArtFiltersBarState();
}

enum _List { set, artist }

class _ArtFiltersBarState extends State<ArtFiltersBar> {
  _List? _open;
  final _portals = {
    _List.set: OverlayPortalController(debugLabel: 'filterSet'),
    _List.artist: OverlayPortalController(debugLabel: 'filterArtist'),
  };

  // Les listes s'ouvrent et se ferment depuis un geste ou une touche
  // (jamais pendant un build).
  void _toggle(_List list) {
    final next = _open == list ? null : list;
    for (final MapEntry(:key, :value) in _portals.entries) {
      key == next ? value.show() : value.hide();
    }
    setState(() => _open = next);
  }

  void _close() {
    if (_open == null) return;
    for (final p in _portals.values) {
      p.hide();
    }
    setState(() => _open = null);
  }

  @override
  void didUpdateWidget(ArtFiltersBar old) {
    super.didUpdateWidget(old);
    // Une autre carte : la liste ouverte n'a plus lieu d'être.
    if (old.options != widget.options && _open != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final o = widget.options;
    final f = widget.filters;
    final total = widget.total;
    final filtering = (total ?? 0) >= 2;
    final artistLabel = AppStrings.of(context)
        .filterArtistLabel(illustrator: widget.illustrator);
    final countText = total == null
        ? null
        : Text(
            AppStrings.of(
              context,
            ).filterCount(widget.shown ?? total, total, filtered: !f.isEmpty),
            key: ForgeKeys.filterCount,
            maxLines: 1,
            style: widget.compact
                ? ForgeText.ui(ForgeSize.caption, color: c.fg3)
                : ForgeText.ui(ForgeSize.body, color: c.fg2),
          );
    final chips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          if (filtering && o.fullArt)
            FilterCheckbox(
              boxKey: ForgeKeys.filterFullArt,
              label: AppStrings.of(context).filterFullArtLabel,
              checked: f.fullArt,
              onTap: () => widget.onFullArt(!f.fullArt),
            ),
          if (filtering && o.sets.isNotEmpty)
            FilterDropdown(
              portal: _portals[_List.set]!,
              buttonKey: ForgeKeys.filterSet,
              clearKey: ForgeKeys.filterSetClear,
              label: AppStrings.of(context).filterSetLabel,
              active: f.set == null
                  ? null
                  : AppStrings.of(context).filterSetActive(f.set!),
              open: _open == _List.set,
              onToggle: () => _toggle(_List.set),
              onClose: _close,
              onClear: () => widget.onSet(null),
              searchHint: AppStrings.of(context).filterSearchHint('extension'),
              options: [
                for (final s in o.sets)
                  (value: s.code, label: filterSetOption(s.code, s.name)),
              ],
              selected: f.set,
              onPick: (v) {
                _close();
                widget.onSet(v);
              },
            ),
          if (filtering && o.artists.isNotEmpty)
            FilterDropdown(
              portal: _portals[_List.artist]!,
              buttonKey: ForgeKeys.filterArtist,
              clearKey: ForgeKeys.filterArtistClear,
              label: artistLabel,
              active: f.artist,
              open: _open == _List.artist,
              onToggle: () => _toggle(_List.artist),
              onClose: _close,
              onClear: () => widget.onArtist(null),
              searchHint: AppStrings.of(context).filterSearchHint(
                widget.illustrator ? 'illustrateur' : 'artiste',
              ),
              options: [for (final a in o.artists) (value: a, label: a)],
              selected: f.artist,
              onPick: (v) {
                _close();
                widget.onArtist(v);
              },
            ),
          if (!f.isEmpty)
            FilterLink(
              key: ForgeKeys.filterClearAll,
              label: AppStrings.of(context).filterClearAllLabel,
              onTap: widget.onClear,
            ),
        ],
      ),
    );
    if (widget.compact) {
      return Padding(
        key: ForgeKeys.filterBar,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            SizedBox(height: 36, child: chips),
            ?countText,
          ],
        ),
      );
    }
    final trailing = widget.trailing;
    return Container(
      key: ForgeKeys.filterBar,
      height: ArtFiltersBar.height,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: 8,
          children: [
            Icon(ForgeIcons.filter, size: 16, color: c.fg2),
            // Une fenêtre étroite fait défiler les filtres, le nombre reste.
            Expanded(child: chips),
            ?countText,
            // La largeur de la ligne, marges comprises (celle du panneau).
            if (trailing != null) trailing(constraints.maxWidth + 56),
          ],
        ),
      ),
    );
  }
}

/// FT-124 : « Aucune impression ne correspond » et « Retirer les filtres »
/// (maquette F6).
class FiltersEmpty extends StatelessWidget {
  const FiltersEmpty({
    super.key,
    required this.cardName,
    required this.active,
    required this.onClear,
  });

  final String cardName;
  final int active;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      key: ForgeKeys.filtersEmpty,
      width: 340,
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              AppStrings.of(context).filtersEmptyTitle,
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
            ),
            Text(
              AppStrings.of(context).filtersEmptyBody(cardName, active),
              style: ForgeText.ui(ForgeSize.body, color: c.fg2),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: ForgeSecondaryButton(
                key: ForgeKeys.filtersEmptyClear,
                label: AppStrings.of(context).filtersEmptyAction,
                onPressed: onClear,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
