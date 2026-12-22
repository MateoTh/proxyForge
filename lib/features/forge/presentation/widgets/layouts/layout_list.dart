import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/game/card_format.dart';
import '../../../domain/models/custom_layout.dart';
import '../../../domain/models/layout_source.dart';
import '../../../domain/models/print_plan.dart';
import '../../../domain/models/print_settings.dart';
import '../../../domain/print_planner.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import 'layout_keys.dart';

/// Gestes d'édition de la liste (desktop, web large) ; absents sur le
/// téléphone et le web étroit (M8, ED9).
class LayoutEditActions {
  const LayoutEditActions({
    required this.onNew,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  final VoidCallback onNew;
  final ValueChanged<String> onEdit;
  final ValueChanged<LayoutSource> onDuplicate;
  final ValueChanged<String> onDelete;
}

/// Résumé d'une fixe sur le papier choisi : « A4 portrait · 3 × 3 · 9
/// cartes » (feuille coupée en deux : « 2 × (3 × 3) »).
String fixedLayoutSummary(
  AppStrings s,
  PrintSettings print,
  CutLayout kind, {
  CardFormat format = CardFormat.magic,
}) {
  final g = PrintPlanner.grid(
    print.paper,
    print.bleed,
    layout: kind,
    format: format,
  );
  final shape = g.split == SheetSplit.none
      ? '${g.columns} × ${g.rows}'
      : '2 × (${g.blockColumns} × ${g.blockRows})';
  return s.layoutSummary(print.paper, g.orientation, shape, g.perPage);
}

/// Résumé d'une perso : « A4 portrait · 3 × 3 · 8 cartes ».
String customLayoutSummary(AppStrings s, CustomLayout layout) =>
    s.layoutSummary(
      layout.paper,
      layout.orientation,
      '${layout.columns} × ${layout.rows}',
      layout.capacity,
    );

/// H4 (Q7) : un jeu aux cartes plus grandes que 63 × 88 mm où la perso ne
/// tient plus.
bool layoutTooLarge(CustomLayout layout, Bleed bleed, CardFormat format) =>
    (format.widthMm > CardFormat.magic.widthMm ||
        format.heightMm > CardFormat.magic.heightMm) &&
    PrintPlanner.check(layout, bleed, format: format).sheet.any;

/// FT-137 (ED1, ED1b, ED6d, ED9, ED11) : la liste de choix encadrée des
/// dispositions — les trois fixes, « Mes dispositions », les perso, puis
/// « Nouvelle disposition… » (sans [edit] : ni actions ni création). La
/// ligne choisie est inversée ; une perso d'un autre papier est grisée,
/// « pour A4 », avec Dupliquer seul. Remplace le segmenté de FT-132 (Q10).
class LayoutList extends StatelessWidget {
  const LayoutList({
    super.key,
    required this.print,
    required this.onFixed,
    required this.onCustom,
    this.edit,
    this.format = CardFormat.magic,
    this.gameName = '',
    this.rowHeight = 40,
  });

  final PrintSettings print;
  final ValueChanged<CutLayout> onFixed;
  final ValueChanged<String> onCustom;
  final LayoutEditActions? edit;
  final CardFormat format;

  /// Nom du jeu courant (H4).
  final String gameName;

  /// 40 sur grand écran, 48 sur téléphone (ED9).
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final active = print.activeLayout;
    final edit = this.edit;
    Widget divider() => Container(height: 1, color: c.bd);
    return Container(
      key: LayoutKeys.list,
      decoration: BoxDecoration(border: Border.all(color: c.bd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final kind in CutLayout.values)
            _LayoutRow(
              key: LayoutKeys.fixed(kind),
              rowId: kind.name,
              height: rowHeight,
              name: s.cutLayoutLabel(kind),
              summary: fixedLayoutSummary(s, print, kind, format: format),
              selected: active == null && print.cutLayout == kind,
              onTap: () => onFixed(kind),
              onDuplicate: edit == null
                  ? null
                  : () => edit.onDuplicate(FixedLayoutSource(kind)),
              duplicateTooltip: s.layoutDuplicateToEdit,
            ),
          if (print.layouts.isNotEmpty) ...[
            divider(),
            Container(
              height: 32,
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.only(left: 12, bottom: 6),
              child: Text(
                s.myLayoutsLegend,
                style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
              ),
            ),
            for (final layout in print.layouts)
              _customRow(s, layout, active, edit),
          ],
          if (edit != null) ...[
            divider(),
            _NewLayoutRow(height: rowHeight, onTap: edit.onNew),
          ],
        ],
      ),
    );
  }

  Widget _customRow(
    AppStrings s,
    CustomLayout layout,
    CustomLayout? active,
    LayoutEditActions? edit,
  ) {
    final otherPaper = layout.paper != print.paper;
    final tooLarge = !otherPaper && layoutTooLarge(layout, print.bleed, format);
    final greyed = otherPaper || tooLarge;
    return _LayoutRow(
      key: LayoutKeys.custom(layout.id),
      rowId: layout.id,
      height: rowHeight,
      name: layout.name,
      summary: otherPaper
          ? s.layoutForPaper(layout.paper)
          : tooLarge
          ? s.layoutTooLarge(gameName)
          : customLayoutSummary(s, layout),
      selected: !greyed && active?.id == layout.id,
      greyed: greyed,
      onTap: greyed ? null : () => onCustom(layout.id),
      onEdit: edit == null || greyed ? null : () => edit.onEdit(layout.id),
      onDuplicate: edit == null
          ? null
          : () => edit.onDuplicate(CustomLayoutSource(layout.id)),
      onDelete: edit == null || greyed ? null : () => edit.onDelete(layout.id),
      duplicateTooltip: s.layoutDuplicateTooltip,
    );
  }
}

/// Ligne de la liste : nom en gras, résumé en mono ; actions (icônes) sur la
/// ligne choisie ou survolée.
class _LayoutRow extends StatefulWidget {
  const _LayoutRow({
    super.key,
    required this.rowId,
    required this.height,
    required this.name,
    required this.summary,
    required this.selected,
    required this.onTap,
    required this.duplicateTooltip,
    this.greyed = false,
    this.onEdit,
    this.onDuplicate,
    this.onDelete,
  });

  final String rowId;
  final double height;
  final String name;
  final String summary;
  final bool selected;
  final bool greyed;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;
  final String duplicateTooltip;

  @override
  State<_LayoutRow> createState() => _LayoutRowState();
}

class _LayoutRowState extends State<_LayoutRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final selected = widget.selected;
    final fg = selected ? c.bg : c.fg1;
    final sub = selected ? c.bg : c.fg3;
    final showActions = selected || _hover;
    Widget action(Key key, IconData icon, String tooltip, VoidCallback tap) =>
        Tooltip(
          message: tooltip,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: key,
              behavior: HitTestBehavior.opaque,
              onTap: tap,
              child: SizedBox.square(
                dimension: 28,
                child: Icon(icon, size: 16, color: fg),
              ),
            ),
          ),
        );
    final text = Row(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          widget.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ForgeText.ui(
            ForgeSize.body,
            color: fg,
            weight: FontWeight.w700,
          ),
        ),
        Flexible(
          child: Text(
            widget.summary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ForgeText.mono(ForgeSize.caption, color: sub),
          ),
        ),
      ],
    );
    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          padding: const EdgeInsets.only(left: 12, right: 6),
          decoration: BoxDecoration(
            color: selected
                ? c.fg1
                : _hover && !widget.greyed
                ? c.hl
                : null,
          ),
          child: Row(
            spacing: 2,
            children: [
              Expanded(
                child: widget.greyed
                    ? Opacity(opacity: .45, child: text)
                    : text,
              ),
              if (widget.onEdit case final onEdit? when showActions)
                action(
                  LayoutKeys.edit(widget.rowId),
                  ForgeIcons.pencil,
                  s.layoutEditTooltip,
                  onEdit,
                ),
              if (widget.onDuplicate case final onDuplicate? when showActions)
                action(
                  LayoutKeys.duplicate(widget.rowId),
                  ForgeIcons.copy,
                  widget.duplicateTooltip,
                  onDuplicate,
                ),
              if (widget.onDelete case final onDelete? when showActions)
                action(
                  LayoutKeys.delete(widget.rowId),
                  ForgeIcons.trash,
                  s.layoutDeleteTooltip,
                  onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewLayoutRow extends StatefulWidget {
  const _NewLayoutRow({required this.height, required this.onTap});

  final double height;
  final VoidCallback onTap;

  @override
  State<_NewLayoutRow> createState() => _NewLayoutRowState();
}

class _NewLayoutRowState extends State<_NewLayoutRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        key: LayoutKeys.newLayout,
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          color: _hover ? c.hl : null,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 8,
            children: [
              Icon(ForgeIcons.plus, size: 16, color: c.fg1),
              Text(
                AppStrings.of(context).newLayoutRow,
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
