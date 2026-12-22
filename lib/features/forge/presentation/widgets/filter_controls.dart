import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_strings.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';

/// Une case à cocher de la ligne de filtres, « Pleine illustration » ou
/// « Sans art modifié » (carré de 14 ; cochée : pastille inversée avec ✓).
class FilterCheckbox extends StatelessWidget {
  const FilterCheckbox({
    super.key,
    required this.boxKey,
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final Key boxKey;
  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final ink = checked ? c.bg : c.fg1;
    return Semantics(
      checked: checked,
      label: label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: boxKey,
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
                  label,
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

typedef FilterOption = ({String value, String label});

/// « Extension ▾ » / « Artiste ▾ », ou le filtre actif inversé avec sa
/// croix ; la liste s'ouvre dessous.
class FilterDropdown extends StatefulWidget {
  const FilterDropdown({
    super.key,
    required this.portal,
    required this.buttonKey,
    this.clearKey,
    required this.label,
    required this.active,
    required this.open,
    required this.onToggle,
    required this.onClose,
    this.onClear,
    required this.searchHint,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final OverlayPortalController portal;
  final Key buttonKey;
  final Key? clearKey;
  final String label;
  final String? active;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onClose;
  final VoidCallback? onClear;
  final String searchHint;
  final List<FilterOption> options;
  final String? selected;
  final ValueChanged<String> onPick;

  @override
  State<FilterDropdown> createState() => _FilterDropdownState();
}

class _FilterDropdownState extends State<FilterDropdown> {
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
                child: FilterList(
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
/// [searchThreshold] valeurs ; Échap la ferme.
class FilterList extends StatefulWidget {
  /// Au-delà, un champ de recherche.
  static const int searchThreshold = 10;

  const FilterList({
    super.key,
    required this.hint,
    required this.options,
    required this.selected,
    required this.onPick,
    required this.onClose,
  });

  final String hint;
  final List<FilterOption> options;
  final String? selected;
  final ValueChanged<String> onPick;
  final VoidCallback onClose;

  @override
  State<FilterList> createState() => _FilterListState();
}

class _FilterListState extends State<FilterList> {
  final _focus = FocusNode(debugLabel: 'filterList');
  final _searchFocus = FocusNode(debugLabel: 'filterSearch');
  String _query = '';

  bool get _searchable => widget.options.length > FilterList.searchThreshold;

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
        // Toute la ligne, pas seulement son texte (au toucher, sans survol).
        behavior: HitTestBehavior.opaque,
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

class FilterLink extends StatelessWidget {
  const FilterLink({super.key, required this.label, required this.onTap});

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
