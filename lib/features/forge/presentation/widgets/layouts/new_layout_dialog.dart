import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/game/card_format.dart';
import '../../../domain/models/layout_source.dart';
import '../../../domain/models/print_settings.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_shadow.dart';
import '../../theme/forge_text.dart';
import '../forge_buttons.dart';
import 'layout_keys.dart';
import 'layout_list.dart';

/// Ouvre « Nouvelle disposition » (ED2) ; rend l'origine et le nom choisis,
/// `null` sur « Annuler ».
Future<(LayoutSource, String)?> showNewLayoutDialog(
  BuildContext context, {
  required PrintSettings print,
  CardFormat format = CardFormat.magic,
  LayoutSource from = const FixedLayoutSource(CutLayout.guillotine),
}) => showDialog<(LayoutSource, String)>(
  context: context,
  builder: (dialog) => Center(
    child: NewLayoutDialog(
      print: print,
      format: format,
      from: from,
      onCreate: (from, name) => Navigator.of(dialog).pop((from, name)),
      onCancel: () => Navigator.of(dialog).pop(),
    ),
  ),
);

/// FT-137 (ED2) : nom prérempli « <origine> — copie » et sélectionné, menu
/// « Partir d'une copie de » (fixes et perso du papier choisi), résumé de
/// l'origine, papier rappelé par une puce et sa note.
class NewLayoutDialog extends StatefulWidget {
  const NewLayoutDialog({
    super.key,
    required this.print,
    required this.from,
    required this.onCreate,
    required this.onCancel,
    this.format = CardFormat.magic,
  });

  final PrintSettings print;
  final LayoutSource from;
  final void Function(LayoutSource from, String name) onCreate;
  final VoidCallback onCancel;
  final CardFormat format;

  static const double width = 460;

  @override
  State<NewLayoutDialog> createState() => _NewLayoutDialogState();
}

class _NewLayoutDialogState extends State<NewLayoutDialog> {
  late LayoutSource _from = widget.from;
  final _name = TextEditingController();
  bool _named = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _fillName();
  }

  /// Le nom suit l'origine tant qu'il n'a pas été tapé.
  void _fillName() {
    final text = AppStrings.of(context).layoutCopyName(_label(_from));
    _name.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _label(LayoutSource from) => switch (from) {
    FixedLayoutSource(:final kind) => AppStrings.of(
      context,
    ).cutLayoutLabel(kind),
    CustomLayoutSource(:final id) =>
      widget.print.layouts.where((l) => l.id == id).firstOrNull?.name ?? '',
  };

  String _summary(LayoutSource from) {
    final s = AppStrings.of(context);
    return switch (from) {
      FixedLayoutSource(:final kind) => fixedLayoutSummary(
        s,
        widget.print,
        kind,
        format: widget.format,
      ),
      CustomLayoutSource(:final id) => switch (widget.print.layouts
          .where((l) => l.id == id)
          .firstOrNull) {
        final l? => customLayoutSummary(s, l),
        null => '',
      },
    };
  }

  List<LayoutSource> get _origins => [
    for (final kind in CutLayout.values) FixedLayoutSource(kind),
    for (final l in widget.print.layouts)
      if (l.paper == widget.print.paper) CustomLayoutSource(l.id),
  ];

  void _create() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    widget.onCreate(_from, name);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = ForgeColors.of(context);
    final label = ForgeText.ui(ForgeSize.body, color: c.fg3);
    final canCreate = _name.text.trim().isNotEmpty;
    return Material(
      color: c.sf,
      child: Container(
        width: NewLayoutDialog.width,
        decoration: BoxDecoration(
          border: Border.all(color: c.bd),
          boxShadow: ForgeShadow.ofColors(c),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 64,
              padding: const EdgeInsets.only(left: 24, right: 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.bd)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.newLayoutTitle,
                      style: ForgeText.ui(
                        ForgeSize.title,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onCancel,
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg1),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(s.layoutNameLabel, style: label),
                  TextField(
                    key: LayoutKeys.newName,
                    controller: _name,
                    autofocus: true,
                    onChanged: (_) => setState(() => _named = true),
                    onSubmitted: (_) => _create(),
                    style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                    decoration: const InputDecoration(isDense: true),
                  ),
                  const SizedBox(height: 8),
                  Text(s.layoutOriginLabel, style: label),
                  _OriginMenu(
                    selected: _from,
                    origins: _origins,
                    label: _label,
                    onChanged: (from) => setState(() {
                      _from = from;
                      if (!_named) _fillName();
                    }),
                  ),
                  Text(
                    _summary(_from),
                    style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    spacing: 8,
                    children: [
                      Text(s.layoutPaperLabel, style: label),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        color: c.sf2,
                        child: Text(
                          s.paperLabel(widget.print.paper),
                          style: ForgeText.mono(
                            ForgeSize.caption,
                            color: c.fg1,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          s.layoutPaperChosen,
                          style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    s.layoutPaperNote,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.bd)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 10,
                children: [
                  ForgeSecondaryButton(
                    label: s.layoutCancel,
                    onPressed: widget.onCancel,
                  ),
                  ForgePrimaryButton(
                    key: LayoutKeys.createAndEdit,
                    label: s.layoutCreateAndEdit,
                    onPressed: canCreate ? _create : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Menu d'origine, au dessin du menu Papier des Réglages.
class _OriginMenu extends StatelessWidget {
  const _OriginMenu({
    required this.selected,
    required this.origins,
    required this.label,
    required this.onChanged,
  });

  final LayoutSource selected;
  final List<LayoutSource> origins;
  final String Function(LayoutSource) label;
  final ValueChanged<LayoutSource> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return PopupMenuButton<LayoutSource>(
      key: LayoutKeys.originMenu,
      tooltip: '',
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final o in origins)
          PopupMenuItem(
            value: o,
            height: 32,
            child: Text(
              label(o),
              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            ),
          ),
      ],
      child: Container(
        height: 36,
        padding: const EdgeInsets.only(left: 12, right: 10),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.bd),
        ),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: Text(
                label(selected),
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(ForgeSize.body, color: c.fg1),
              ),
            ),
            Icon(ForgeIcons.chevDown, size: 16, color: c.fg3),
          ],
        ),
      ),
    );
  }
}
