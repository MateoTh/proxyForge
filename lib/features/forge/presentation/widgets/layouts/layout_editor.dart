import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/game/card_format.dart';
import '../../../domain/models/custom_layout.dart';
import '../../../domain/models/layout_check.dart';
import '../../../domain/models/print_plan.dart';
import '../../../domain/models/print_settings.dart';
import '../../../domain/print_planner.dart';
import '../../../domain/studio3_writer.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../forge_buttons.dart';
import '../forge_segmented.dart';
import '../settings_groups.dart';
import 'layout_keys.dart';
import 'layout_sheet.dart';

/// FT-137 (ED3 à ED7, ED10, ED12) : l'éditeur plein écran d'une perso. Rien
/// n'est enregistré avant « Enregistrer » ; « Annuler » abandonne et ferme ;
/// le retour demande confirmation s'il reste des modifications (D7).
class LayoutEditor extends StatefulWidget {
  const LayoutEditor({
    super.key,
    required this.layout,
    required this.bleed,
    required this.takenNames,
    required this.onSave,
    required this.onClose,
    required this.onDuplicate,
    required this.onDelete,
    this.format = CardFormat.magic,
    this.onExportCutFile,
  });

  /// FT-137 L3 : « Exporter le fichier de coupe (.studio3) » de la perso
  /// enregistrée ; `null` : pas de bouton.
  final VoidCallback? onExportCutFile;

  /// La perso enregistrée.
  final CustomLayout layout;
  final Bleed bleed;
  final CardFormat format;

  /// Noms déjà pris (autres perso, fixes), casse ignorée (D4).
  final Set<String> takenNames;
  final ValueChanged<CustomLayout> onSave;
  final VoidCallback onClose;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  static const double columnWidth = 340;

  @override
  State<LayoutEditor> createState() => _LayoutEditorState();
}

class _LayoutEditorState extends State<LayoutEditor> {
  late CustomLayout _draft = widget.layout;
  late final TextEditingController _name = TextEditingController(
    text: widget.layout.name,
  );

  @override
  void didUpdateWidget(LayoutEditor old) {
    super.didUpdateWidget(old);
    // Une autre perso : on repart de ses valeurs ; la même (enregistrée) :
    // le brouillon reste.
    if (old.layout.id != widget.layout.id) {
      _draft = widget.layout;
      _name.text = widget.layout.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  CustomLayout get _current => _draft.withName(_name.text.trim());

  bool get _dirty => _current != widget.layout;

  String? _nameError(AppStrings s) {
    final name = _name.text.trim();
    if (name.isEmpty) return s.layoutNameEmpty;
    final lower = name.toLowerCase();
    if (widget.takenNames.any((t) => t.trim().toLowerCase() == lower)) {
      return s.layoutNameTaken;
    }
    return null;
  }

  void _edit(CustomLayout Function(CustomLayout) change) =>
      setState(() => _draft = change(_draft));

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.discardTitle),
        content: Text(s.discardBody(widget.layout.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(s.keepEditing),
          ),
          ForgeDestructiveButton(
            label: s.discardChanges,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _back() async {
    if (await _confirmDiscard() && mounted) widget.onClose();
  }

  Future<void> _duplicate() async {
    if (await _confirmDiscard() && mounted) widget.onDuplicate();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final check = PrintPlanner.check(
      _draft,
      widget.bleed,
      format: widget.format,
    );
    final nameError = _nameError(s);
    final dirty = _dirty;
    final canSave = dirty && !check.isError && nameError == null;
    final status = check.isError
        ? s.layoutFixOverflow
        : dirty && nameError != null
        ? nameError
        : dirty
        ? s.layoutUnsaved
        : s.layoutSaved;
    return Material(
      key: LayoutKeys.editor,
      color: c.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(s, c),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _sheetArea(s, c, check)),
                Container(
                  width: LayoutEditor.columnWidth,
                  decoration: BoxDecoration(
                    color: c.sf,
                    border: Border(left: BorderSide(color: c.bd)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: _column(s, c, check),
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 28),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.bd)),
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Text(
                    status,
                    key: LayoutKeys.status,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                  ),
                ),
                if (widget.onExportCutFile case final export?
                    when exportsCutFile(_draft, format: widget.format))
                  ForgeSecondaryButton(
                    key: LayoutKeys.exportCutFile,
                    icon: ForgeIcons.download,
                    label: s.exportCutFile,
                    onPressed: _dirty || check.isError ? null : export,
                  ),
                ForgeSecondaryButton(
                  key: LayoutKeys.cancel,
                  label: s.layoutCancel,
                  onPressed: widget.onClose,
                ),
                LayoutSaveButton(
                  key: LayoutKeys.save,
                  enabled: canSave,
                  label: s.layoutSave,
                  onPressed: () => widget.onSave(_current),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(AppStrings s, ForgeColors c) => Container(
    height: 56,
    padding: const EdgeInsets.only(left: 4, right: 16),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: c.bd)),
    ),
    child: Row(
      spacing: 10,
      children: [
        IconButton(
          key: LayoutKeys.editorBack,
          tooltip: s.layoutBackTooltip,
          onPressed: _back,
          icon: Icon(ForgeIcons.chevLeft, size: 20, color: c.fg1),
        ),
        Text(
          s.layoutRowLabel,
          style: ForgeText.ui(ForgeSize.body, color: c.fg3),
        ),
        SizedBox(
          width: 230,
          child: Semantics(
            label: s.layoutNameField,
            child: TextField(
              key: LayoutKeys.editorName,
              controller: _name,
              onChanged: (_) => setState(() {}),
              style: ForgeText.ui(
                ForgeSize.body,
                color: c.fg1,
                weight: FontWeight.w700,
              ),
              decoration: const InputDecoration(isDense: true),
            ),
          ),
        ),
        // L'origine et le papier prennent la place libre ; ils ne se
        // tronquent qu'au besoin.
        Expanded(
          child: Row(
            spacing: 10,
            children: [
              Flexible(
                child: Text(
                  s.layoutCopyOf(s.cutLayoutLabel(_draft.kind)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                ),
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  color: c.sf2,
                  child: Text(
                    s.paperLabel(_draft.paper),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                  ),
                ),
              ),
            ],
          ),
        ),
        _LinkButton(
          key: LayoutKeys.editorDuplicate,
          icon: ForgeIcons.copy,
          label: s.layoutDuplicate,
          onTap: _duplicate,
        ),
        _LinkButton(
          key: LayoutKeys.editorDelete,
          icon: ForgeIcons.trash,
          label: s.layoutDelete,
          onTap: widget.onDelete,
        ),
      ],
    ),
  );

  Widget _sheetArea(AppStrings s, ForgeColors c, LayoutCheck check) {
    final problem = check.isError || check.isWarning;
    return LayoutBuilder(
      builder: (context, constraints) {
        final (pageW, pageH) = _draft.pageSize;
        final roomH = constraints.maxHeight - 48 - 28 - (problem ? 76 : 0);
        final roomW = constraints.maxWidth - 64;
        final k = math.max(
          .1,
          math.min(roomW / pageW, math.max(40.0, roomH) / pageH),
        );
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            LayoutSheet(
              layout: _draft,
              bleed: widget.bleed,
              format: widget.format,
              size: Size(pageW * k, pageH * k),
              error: check.isError,
              onToggle: (pos) => _edit((l) => l.toggleBlank(pos)),
            ),
            Text(
              s.gridLegend(
                _draft.paper,
                _draft.orientation,
                check.gridWidth,
                check.gridHeight,
              ),
              key: LayoutKeys.legend,
              style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
            ),
            if (problem)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _Problem(check: check),
              ),
          ],
        );
      },
    );
  }

  Widget _column(AppStrings s, ForgeColors c, LayoutCheck check) {
    final l = _draft;
    final silhouette = l.kind == CutLayout.silhouette;
    final exportable = exportsCutFile(l, format: widget.format);
    final note = ForgeText.ui(ForgeSize.caption, color: c.fg3);
    Widget line(String label, Widget control) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 30),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.ui(ForgeSize.body, color: c.fg3),
            ),
          ),
          control,
        ],
      ),
    );
    Widget mm(
      LayoutField f,
      double value,
      String display, {
      required CustomLayout Function(CustomLayout, double) set,
    }) => MmField(
      field: f,
      display: display,
      onMinus: () => _edit((l) => set(l, value - CustomLayout.buttonStep)),
      onPlus: () => _edit((l) => set(l, value + CustomLayout.buttonStep)),
      onTyped: (text) {
        final v = s.parseMm(text);
        if (v != null) _edit((l) => set(l, v));
      },
    );
    final blanks = [
      for (final p in _allSlots(l))
        if (l.isBlank(p)) l.slotNumber(p),
    ]..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Text(
          s.cardsPerSheet(l.capacity),
          key: LayoutKeys.count,
          style: ForgeText.display(
            28,
            color: check.isError ? c.er : c.fg1,
          ).copyWith(height: 1.1),
        ),
        Text(
          s.cardsReminder(
            widget.format.widthMm,
            widget.format.heightMm,
            widget.bleed,
          ),
          style: note,
        ),
        Container(height: 1, color: c.bd),
        if (silhouette)
          SettingsAttached(
            legend: s.silhouetteMarksLegend,
            children: [
              Text(s.silhouetteMarksNote, style: note),
              if (!exportable) Text(s.cutFileOnlyA4, style: note),
            ],
          ),
        line(
          s.orientationLabel,
          settingsGreyed(
            silhouette,
            SizedBox(
              width: 200,
              child: ForgeSegmented<PageOrientation>(
                values: PageOrientation.values,
                selected: l.orientation,
                label: s.orientationValue,
                onChanged: (o) => _edit((l) => l.withOrientation(o)),
                expand: true,
                equal: true,
              ),
            ),
          ),
        ),
        line(
          s.columnsLabel,
          SettingsStepper(
            value: '${l.columns}',
            valueKey: LayoutKeys.field(LayoutField.columns),
            minusKey: LayoutKeys.minus(LayoutField.columns),
            plusKey: LayoutKeys.plus(LayoutField.columns),
            onMinus: l.columns > 1
                ? () => _edit((l) => l.withColumns(l.columns - 1))
                : null,
            onPlus: l.columns < CustomLayout.maxCount
                ? () => _edit((l) => l.withColumns(l.columns + 1))
                : null,
          ),
        ),
        line(
          s.rowsLabel,
          SettingsStepper(
            value: '${l.rows}',
            valueKey: LayoutKeys.field(LayoutField.rows),
            minusKey: LayoutKeys.minus(LayoutField.rows),
            plusKey: LayoutKeys.plus(LayoutField.rows),
            onMinus: l.rows > 1
                ? () => _edit((l) => l.withRows(l.rows - 1))
                : null,
            onPlus: l.rows < CustomLayout.maxCount
                ? () => _edit((l) => l.withRows(l.rows + 1))
                : null,
          ),
        ),
        line(
          s.gapXLabel,
          mm(
            LayoutField.gapX,
            l.gapX,
            s.gapMm(l.gapX),
            set: (l, v) => l.withGapX(v),
          ),
        ),
        line(
          s.gapYLabel,
          mm(
            LayoutField.gapY,
            l.gapY,
            s.gapMm(l.gapY),
            set: (l, v) => l.withGapY(v),
          ),
        ),
        SettingsAttached(
          legend: s.offsetLegend,
          children: [
            line(
              s.offsetXLabel,
              mm(
                LayoutField.offsetX,
                l.offsetX,
                s.signedMm(l.offsetX),
                set: (l, v) => l.withOffsetX(v),
              ),
            ),
            line(
              s.offsetYLabel,
              mm(
                LayoutField.offsetY,
                l.offsetY,
                s.signedMm(l.offsetY),
                set: (l, v) => l.withOffsetY(v),
              ),
            ),
            if (l.offsetX == 0 && l.offsetY == 0)
              Text(s.gridCentred, style: note)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: _LinkButton(
                  key: LayoutKeys.recentre,
                  label: s.recentre,
                  onTap: () => _edit((l) => l.recentred()),
                ),
              ),
            if (silhouette) Text(s.calibrationOffsetNote, style: note),
          ],
        ),
        Text(s.keyboardNote, style: note),
        line(
          s.emptySlotsLabel,
          blanks.isEmpty
              ? Text(
                  s.emptySlotsNone,
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                )
              : const SizedBox.shrink(),
        ),
        if (blanks.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: Text(
                  s.emptySlotsSummary(blanks),
                  style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                ),
              ),
              _LinkButton(
                key: LayoutKeys.fillAll,
                label: s.fillAll,
                onTap: () => _edit((l) => l.filled()),
              ),
            ],
          ),
        Text(s.emptySlotsHint, style: note),
      ],
    );
  }

  static List<SlotPos> _allSlots(CustomLayout l) => [
    for (var r = 0; r < l.rows; r++)
      for (var c = 0; c < l.columns; c++) (c, r),
  ];
}

/// Message de dépassement sous la feuille : erreur (filet rouge) ou
/// avertissement (filet ambre).
class _Problem extends StatelessWidget {
  const _Problem({required this.check});

  final LayoutCheck check;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final (lead, advice, color) = check.sheet.any
        ? (s.sheetOverflow(check.sheet), s.sheetOverflowAdvice, c.er)
        : check.marks.any
        ? (s.marksOverflow(check.marks), s.sheetOverflowAdvice, c.er)
        : (
            s.printableOverflow(check.printable),
            s.printableOverflowAdvice,
            c.wa,
          );
    return Container(
      key: LayoutKeys.problem,
      constraints: const BoxConstraints(maxWidth: 620),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Icon(ForgeIcons.alert, size: 18, color: color),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: lead,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' $advice'),
                ],
              ),
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
          ),
        ],
      ),
    );
  }
}

/// « Enregistrer » : principal, inerte tant qu'il n'y a rien à enregistrer
/// ou qu'une erreur bloque.
class LayoutSaveButton extends StatelessWidget {
  const LayoutSaveButton({
    super.key,
    required this.enabled,
    required this.label,
    required this.onPressed,
  });

  final bool enabled;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      ForgePrimaryButton(label: label, onPressed: enabled ? onPressed : null);
}

/// Champ mm entre − et + (M5) : la valeur s'affiche avec son unité ; tapée,
/// elle est lue à la validation ou à la perte du focus (arrondie au 0,05 et
/// bornée par la perso, D1, D2) ; illisible, l'ancienne revient.
class MmField extends StatefulWidget {
  const MmField({
    super.key,
    required this.field,
    required this.display,
    required this.onMinus,
    required this.onPlus,
    required this.onTyped,
  });

  final LayoutField field;
  final String display;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<String> onTyped;

  @override
  State<MmField> createState() => _MmFieldState();
}

class _MmFieldState extends State<MmField> {
  late final _controller = TextEditingController(text: widget.display);
  final _focus = FocusNode();
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      } else if (_typing) {
        _commit();
      }
    });
  }

  @override
  void didUpdateWidget(MmField old) {
    super.didUpdateWidget(old);
    if (!_typing && _controller.text != widget.display) {
      _controller.text = widget.display;
    }
  }

  void _commit() {
    final text = _controller.text;
    _typing = false;
    _controller.text = widget.display;
    widget.onTyped(text);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    Widget button(Key key, IconData icon, VoidCallback onTap) => MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: SettingsStepper.cell,
          child: Icon(icon, size: 14, color: c.fg1),
        ),
      ),
    );
    final divider = Container(
      width: 1,
      height: SettingsStepper.cell,
      color: c.bd,
    );
    return Container(
      height: SettingsStepper.cell + 2,
      decoration: BoxDecoration(border: Border.all(color: c.bd)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            LayoutKeys.minus(widget.field),
            ForgeIcons.minus,
            widget.onMinus,
          ),
          divider,
          SizedBox(
            width: 62,
            child: TextField(
              key: LayoutKeys.field(widget.field),
              controller: _controller,
              focusNode: _focus,
              textAlign: TextAlign.center,
              onChanged: (_) => _typing = true,
              onSubmitted: (_) {
                _typing = true;
                _commit();
              },
              style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          divider,
          button(LayoutKeys.plus(widget.field), ForgeIcons.plus, widget.onPlus),
        ],
      ),
    );
  }
}

/// Lien souligné en gras, avec icône facultative (« Dupliquer »,
/// « Recentrer », « Tout remplir »).
class _LinkButton extends StatelessWidget {
  const _LinkButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final icon = this.icon;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (icon != null) Icon(icon, size: 16, color: c.fg1),
              Text(
                label,
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
