import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_strings.dart';
import '../../domain/models/print_settings.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';

/// Forme du champ « Côtés à imprimer » (FT-139, DC14 et Q4).
enum CardSidesForm {
  /// Libellé, champ de 236, portée.
  full,

  /// Champ de 196 avec son pictogramme, « Réglage (les deux) ».
  short,

  /// Pictogramme et « Réglage », « Les deux », « Avant » ou « Arrière ».
  shortest;

  /// Largeurs de ligne à partir desquelles le menu est complet ou court ;
  /// avec trois filtres (« Pleine illustration »), la ligne est plus chargée.
  static const double fullMinWidth = 1200;
  static const double crowdedFullMinWidth = 1370;
  static const double crowdedShortMinWidth = 1080;

  /// À trois filtres, le mot « Exemplaires » et le texte de « Retirer du
  /// deck » cèdent plus tôt.
  static const double crowdedLabelMinWidth = 1000;
  static const double crowdedLinkMinWidth = 910;

  static CardSidesForm of(double rowWidth, {required bool crowded}) {
    if (!crowded) return rowWidth >= fullMinWidth ? full : short;
    if (rowWidth >= crowdedFullMinWidth) return full;
    return rowWidth >= crowdedShortMinWidth ? short : shortest;
  }
}

/// « Côtés à imprimer » au bout de la ligne des filtres du panneau (FT-139,
/// DC1 à DC3, DC7, DC12 à DC14) : filet, libellé, menu, portée. Sans
/// libellé, le libellé et la portée passent dans l'infobulle.
class CardSidesControl extends StatelessWidget {
  const CardSidesControl({
    super.key,
    required this.value,
    required this.deck,
    required this.copies,
    required this.form,
    required this.onChanged,
  });

  final TwoSidedPrint? value;
  final TwoSidedPrint deck;
  final int copies;
  final CardSidesForm form;
  final ValueChanged<TwoSidedPrint?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final full = form == CardSidesForm.full;
    final menu = CardSidesMenu(
      key: ForgeKeys.sidesMenu,
      value: value,
      deck: deck,
      copies: copies,
      onChanged: onChanged,
      width: switch (form) {
        CardSidesForm.full => CardSidesMenu.menuWidth,
        CardSidesForm.short => 196,
        CardSidesForm.shortest => null,
      },
      icon: !full,
      defaultLabel: switch (form) {
        CardSidesForm.full => s.sidesPerSetting(deck),
        CardSidesForm.short => s.sidesPerSettingShort(deck),
        CardSidesForm.shortest => s.sidesPerSettingShortest,
      },
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Container(
          key: ForgeKeys.sidesDivider,
          width: 1,
          height: 20,
          color: c.bd,
        ),
        if (full) ...[
          ExcludeSemantics(
            child: Text(
              s.sidesToPrintLabel,
              maxLines: 1,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
          ),
          menu,
          ExcludeSemantics(
            child: Text(
              s.sidesScope(copies),
              maxLines: 1,
              style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
            ),
          ),
        ] else
          Tooltip(
            message: s.sidesSemantics(value, deck, copies),
            excludeFromSemantics: true,
            child: menu,
          ),
      ],
    );
  }
}

/// Le champ et son menu de quatre valeurs (FT-139) : « Selon le réglage »
/// (`null`), « Les deux », « Avant », « Arrière ». Une exception passe le
/// champ en gras, filet `fg1`. Le menu s'ouvre à 4 px sous le champ, aligné à
/// droite, 236 px au moins ; Échap ou un clic dehors le ferme.
class CardSidesMenu extends StatefulWidget {
  const CardSidesMenu({
    super.key,
    required this.value,
    required this.deck,
    required this.copies,
    required this.onChanged,
    required this.defaultLabel,
    this.width,
    this.height = 28,
    this.icon = false,
  });

  static const double menuWidth = 236;
  static const double itemHeight = 36;

  final TwoSidedPrint? value;

  /// Le réglage « Cartes à deux côtés » du deck.
  final TwoSidedPrint deck;
  final int copies;
  final ValueChanged<TwoSidedPrint?> onChanged;

  /// Texte du champ pour « Selon le réglage », selon la place.
  final String defaultLabel;

  /// `null` : largeur du contenu.
  final double? width;
  final double height;

  /// Pictogramme de retournement devant le texte (champ sans libellé).
  final bool icon;

  @override
  State<CardSidesMenu> createState() => _CardSidesMenuState();
}

class _CardSidesMenuState extends State<CardSidesMenu> {
  final _link = LayerLink();
  final _group = Object();
  final _portal = OverlayPortalController(debugLabel: 'cardSides');
  final _focus = FocusNode(debugLabel: 'cardSides');
  bool _open = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _toggle() => _open ? _close() : _show();

  void _show() {
    _portal.show();
    setState(() => _open = true);
    // Le menu prend le focus pour recevoir Échap avant le panneau.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) _focus.requestFocus();
    });
  }

  void _close() {
    if (!_open) return;
    _portal.hide();
    setState(() => _open = false);
  }

  void _pick(TwoSidedPrint? value) {
    _close();
    if (value != widget.value) widget.onChanged(value);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final w = widget;
    final value = w.value;
    final exception = value != null;
    final text = Text(
      exception ? s.twoSidedLabel(value) : w.defaultLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ForgeText.ui(
        ForgeSize.body,
        color: c.fg1,
        weight: exception ? FontWeight.w700 : FontWeight.w400,
      ),
    );
    return TapRegion(
      groupId: _group,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: _overlay,
          child: Semantics(
            button: true,
            expanded: _open,
            label: s.sidesSemantics(value, w.deck, w.copies),
            excludeSemantics: true,
            onTap: _toggle,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggle,
                child: Container(
                  width: w.width,
                  height: w.height,
                  padding: const EdgeInsets.only(left: 10, right: 6),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: exception || _open ? c.fg1 : c.bd,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: w.width == null
                        ? MainAxisSize.min
                        : MainAxisSize.max,
                    spacing: 6,
                    children: [
                      if (w.icon) Icon(ForgeIcons.dfc, size: 14, color: c.fg1),
                      if (w.width == null) text else Expanded(child: text),
                      Icon(ForgeIcons.chevDown, size: 16, color: c.fg1),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final field = _link.leaderSize?.width ?? 0;
    return CompositedTransformFollower(
      link: _link,
      targetAnchor: Alignment.bottomRight,
      followerAnchor: Alignment.topRight,
      offset: const Offset(0, 4),
      child: Align(
        alignment: Alignment.topRight,
        child: TapRegion(
          groupId: _group,
          onTapOutside: (_) => _close(),
          child: Focus(
            focusNode: _focus,
            onKeyEvent: _onKey,
            child: Container(
              width: field > CardSidesMenu.menuWidth
                  ? field
                  : CardSidesMenu.menuWidth,
              decoration: BoxDecoration(
                color: c.sf,
                border: Border.all(color: c.fg1),
                boxShadow: ForgeShadow.ofColors(c),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final v in const [
                      null,
                      TwoSidedPrint.both,
                      TwoSidedPrint.front,
                      TwoSidedPrint.back,
                    ])
                      _SidesItem(
                        key: ForgeKeys.sidesOption(v),
                        label: v == null
                            ? s.sidesPerSetting(widget.deck)
                            : s.twoSidedLabel(v),
                        on: v == widget.value,
                        onTap: () => _pick(v),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidesItem extends StatefulWidget {
  const _SidesItem({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  State<_SidesItem> createState() => _SidesItemState();
}

class _SidesItemState extends State<_SidesItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final on = widget.on;
    final ink = on ? c.bg : c.fg1;
    return Semantics(
      button: true,
      selected: on,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            height: CardSidesMenu.itemHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            color: on
                ? c.fg1
                : _hover
                ? c.sf2
                : null,
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      ForgeSize.body,
                      color: ink,
                      weight: on ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
                if (on) Icon(ForgeIcons.check, size: 16, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
