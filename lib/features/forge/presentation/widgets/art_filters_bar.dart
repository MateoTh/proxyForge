import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/art_filters.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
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

  /// Au-delà, une liste a un champ de recherche.
  static const int searchThreshold = 10;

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
            _FullArtBox(
              checked: f.fullArt,
              onTap: () => widget.onFullArt(!f.fullArt),
            ),
          if (filtering && o.sets.isNotEmpty)
            _FilterDropdown(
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
            _FilterDropdown(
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
            _Link(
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

/// La case « Pleine illustration » (carré de 14 ; cochée : pastille
/// inversée avec ✓).
class _FullArtBox extends StatelessWidget {
  const _FullArtBox({required this.checked, required this.onTap});

  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final ink = checked ? c.bg : c.fg1;
    return Semantics(
      checked: checked,
      label: AppStrings.of(context).filterFullArtLabel,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: ForgeKeys.filterFullArt,
          onTap: onTap,
          child: Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: checked ? c.fg1 : null,
              border: Border.all(color: checked ? c.fg1 : c.bd),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    border: Border.all(color: ink, width: 1.5),
                  ),
                  child: checked
                      ? Icon(ForgeIcons.check, size: 11, color: ink)
                      : null,
                ),
                Text(
                  AppStrings.of(context).filterFullArtLabel,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: ink,
                    weight: checked ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Option = ({String value, String label});

/// « Extension ▾ » / « Artiste ▾ », ou le filtre actif inversé avec sa
/// croix ; la liste s'ouvre dessous.
class _FilterDropdown extends StatefulWidget {
  const _FilterDropdown({
    required this.portal,
    required this.buttonKey,
    required this.clearKey,
    required this.label,
    required this.active,
    required this.open,
    required this.onToggle,
    required this.onClose,
    required this.onClear,
    required this.searchHint,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final OverlayPortalController portal;
  final Key buttonKey;
  final Key clearKey;
  final String label;
  final String? active;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onClose;
  final VoidCallback onClear;
  final String searchHint;
  final List<_Option> options;
  final String? selected;
  final ValueChanged<String> onPick;

  @override
  State<_FilterDropdown> createState() => _FilterDropdownState();
}

class _FilterDropdownState extends State<_FilterDropdown> {
  final _link = LayerLink();
  final _group = Object();

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final active = widget.active;
    final on = active != null;
    final ink = on ? c.bg : c.fg1;
    return TapRegion(
      groupId: _group,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: widget.portal,
          overlayChildBuilder: (context) => CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomLeft,
            offset: const Offset(0, 4),
            child: Align(
              alignment: Alignment.topLeft,
              child: TapRegion(
                groupId: _group,
                onTapOutside: (_) => widget.onClose(),
                child: _FilterList(
                  hint: widget.searchHint,
                  options: widget.options,
                  selected: widget.selected,
                  onPick: widget.onPick,
                  onClose: widget.onClose,
                ),
              ),
            ),
          ),
          child: Container(
            height: 28,
            decoration: BoxDecoration(
              color: on ? c.fg1 : null,
              border: Border.all(color: on ? c.fg1 : c.bd),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MergeSemantics(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: widget.buttonKey,
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onToggle,
                      child: Padding(
                        padding: EdgeInsets.only(left: 10, right: on ? 4 : 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 220),
                              child: Text(
                                active ?? widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ForgeText.ui(
                                  ForgeSize.body,
                                  color: ink,
                                  weight: on
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (!on)
                              Icon(ForgeIcons.chevDown, size: 16, color: ink),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (on)
                  Semantics(
                    container: true,
                    button: true,
                    label: AppStrings.of(context).filterClearLabel,
                    excludeSemantics: true,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        key: widget.clearKey,
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onClear,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 2, right: 8),
                          child: Icon(ForgeIcons.x, size: 14, color: ink),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La liste ouverte : 280 de large, 250 au plus, recherche au-delà de
/// [ArtFiltersBar.searchThreshold] valeurs ; Échap la ferme.
class _FilterList extends StatefulWidget {
  const _FilterList({
    required this.hint,
    required this.options,
    required this.selected,
    required this.onPick,
    required this.onClose,
  });

  final String hint;
  final List<_Option> options;
  final String? selected;
  final ValueChanged<String> onPick;
  final VoidCallback onClose;

  @override
  State<_FilterList> createState() => _FilterListState();
}

class _FilterListState extends State<_FilterList> {
  final _focus = FocusNode(debugLabel: 'filterList');
  final _searchFocus = FocusNode(debugLabel: 'filterSearch');
  String _query = '';

  bool get _searchable => widget.options.length > ArtFiltersBar.searchThreshold;

  @override
  void initState() {
    super.initState();
    // La page a déjà le focus : la liste le prend pour recevoir Échap avant
    // le panneau.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      (_searchable ? _searchFocus : _focus).requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final o in widget.options)
        if (q.isEmpty ||
            o.label.toLowerCase().contains(q) ||
            o.value.toLowerCase().contains(q))
          o,
    ];
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      // Les flèches restent au champ de recherche (la page les prend pour
      // changer d'exemplaire).
      child: DefaultTextEditingShortcuts(
        child: Container(
          key: ForgeKeys.filterList,
          width: 280,
          constraints: const BoxConstraints(maxHeight: 250),
          decoration: BoxDecoration(
            color: c.sf,
            border: Border.all(color: c.fg1),
            boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_searchable)
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.bd)),
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        Icon(ForgeIcons.search, size: 16, color: c.fg2),
                        Expanded(
                          child: TextField(
                            key: ForgeKeys.filterSearch,
                            focusNode: _searchFocus,
                            onChanged: (v) => setState(() => _query = v),
                            style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                            cursorColor: c.fg1,
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: widget.hint,
                              hintStyle: ForgeText.ui(
                                ForgeSize.body,
                                color: c.fg3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: [
                      for (final o in shown)
                        _ListItem(
                          key: ForgeKeys.filterOption(o.value),
                          label: o.label,
                          on: o.value == widget.selected,
                          onTap: () => widget.onPick(o.value),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListItem extends StatefulWidget {
  const _ListItem({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  State<_ListItem> createState() => _ListItemState();
}

class _ListItemState extends State<_ListItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final on = widget.on;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.centerLeft,
          color: on ? c.fg1 : (_hover ? c.sf2 : null),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.ui(
              ForgeSize.body,
              color: on ? c.bg : c.fg1,
              weight: on ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          label,
          style: ForgeText.ui(ForgeSize.body, color: c.fg1).copyWith(
            decoration: TextDecoration.underline,
            decorationColor: c.fg1,
          ),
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
