import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/deck_archive/deck_import.dart';
import '../../domain/design_library.dart';
import '../cubit/deck_transfer_state.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_buttons.dart';

/// FT-121 (E6) : un nom de design du deck importé existe déjà dans Mes
/// designs avec une autre image. Rien n'est écrit avant « Importer le
/// deck » ; rend les choix, ou `null` pour « Annuler l'import ».
class DeckConflictDialog extends StatefulWidget {
  const DeckConflictDialog({
    super.key,
    required this.conflicts,
    required this.thumbnailImage,
  });

  final DeckImportConflicts conflicts;
  final ThumbnailImage thumbnailImage;

  static const double width = 640;

  static Future<Map<String, ConflictResolution>?> show(
    BuildContext context,
    DeckImportConflicts conflicts,
    ThumbnailImage thumbnailImage,
  ) => showDialog<Map<String, ConflictResolution>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => DeckConflictDialog(
      conflicts: conflicts,
      thumbnailImage: thumbnailImage,
    ),
  );

  @override
  State<DeckConflictDialog> createState() => _DeckConflictDialogState();
}

class _DeckConflictDialogState extends State<DeckConflictDialog> {
  final _choices = <String, ConflictChoice>{};
  final _names = <String, TextEditingController>{};

  DeckImportPlan get _plan => widget.conflicts.plan;
  DesignLibrary get _library => widget.conflicts.library;
  List<DesignImportItem> get _items => _plan.conflicts;

  @override
  void initState() {
    super.initState();
    for (final item in _items) {
      final name = item.incoming.name;
      _choices[name] = ConflictChoice.rename;
      _names[name] = TextEditingController(
        text: proposedName(name, _library, _plan),
      )..addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in _names.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, ConflictResolution> get _resolutions => {
    for (final item in _items)
      item.incoming.name: switch (_choices[item.incoming.name]!) {
        ConflictChoice.rename => ConflictResolution.rename(
          _names[item.incoming.name]!.text.trim(),
        ),
        ConflictChoice.replace => const ConflictResolution.replace(),
        ConflictChoice.keepMine => const ConflictResolution.keepMine(),
      },
  };

  bool _keepImpossible(DesignImportItem item) =>
      item.existing!.identity != item.incoming.identity;

  void _applyAll(ConflictChoice choice) => setState(() {
    for (final item in _items) {
      if (choice == ConflictChoice.keepMine && _keepImpossible(item)) continue;
      _choices[item.incoming.name] = choice;
    }
  });

  String? _errorText(String name, ResolutionError? error) => switch (error) {
    ResolutionError.nameEmpty => AppStrings.of(context).conflictNameEmpty,
    ResolutionError.nameTaken => AppStrings.of(
      context,
    ).conflictNameTaken(_names[name]!.text.trim()),
    ResolutionError.nameBracket => AppStrings.of(context).conflictNameBracket,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final errors = resolutionErrors(_plan, _resolutions, _library);
    final single = _items.length == 1;
    final title = single
        ? AppStrings.of(context).conflictTitleOne
        : AppStrings.of(context).conflictTitleMany(_items.length);
    final text = single
        ? AppStrings.of(context).conflictTextOne(_items.single.incoming.name)
        : AppStrings.of(context).conflictTextMany;
    return Dialog(
      key: ForgeKeys.conflictDialog,
      backgroundColor: c.bg,
      shape: RoundedRectangleBorder(side: BorderSide(color: c.fg1)),
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: DeckConflictDialog.width,
          maxHeight: 620,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.bd)),
              ),
              child: Text(
                title,
                style: ForgeText.ui(
                  ForgeSize.title,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Text(
                      text,
                      style: ForgeText.ui(ForgeSize.body, color: c.fg2),
                    ),
                    if (single)
                      ..._singleBody(context, _items.single, errors)
                    else ...[
                      _applyAllRow(context),
                      for (final item in _items)
                        _ConflictRow(
                          item: item,
                          choice: _choices[item.incoming.name]!,
                          name: _names[item.incoming.name]!,
                          error: _errorText(
                            item.incoming.name,
                            errors[item.incoming.name],
                          ),
                          keepImpossible: _keepImpossible(item),
                          thumbnailImage: widget.thumbnailImage,
                          onChoice: (v) =>
                              setState(() => _choices[item.incoming.name] = v),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.bd)),
              ),
              child: Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Text(
                      single
                          ? ''
                          : AppStrings.of(context)
                                .conflictFooter(_items.length),
                      style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                    ),
                  ),
                  ForgeSecondaryButton(
                    key: ForgeKeys.conflictCancel,
                    label: AppStrings.of(context).conflictCancel,
                    height: 36,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  ForgePrimaryButton.flat(
                    key: ForgeKeys.conflictConfirm,
                    label: AppStrings.of(context).conflictConfirm,
                    onPressed: errors.isEmpty
                        ? () => Navigator.of(context).pop(_resolutions)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _singleBody(
    BuildContext context,
    DesignImportItem item,
    Map<String, ResolutionError> errors,
  ) {
    final name = item.incoming.name;
    final choice = _choices[name]!;
    final controller = _names[name]!;
    final impossible = _keepImpossible(item);
    void choose(ConflictChoice v) => setState(() => _choices[name] = v);
    return [
      Row(
        spacing: 16,
        children: [
          Expanded(
            child: _Thumb(
              label: AppStrings.of(context).conflictMine,
              detail: AppStrings.of(context)
                  .conflictMineDetail(item.existing!.createdAt),
              image: widget.thumbnailImage(Uri.file(item.existing!.frontPath)),
            ),
          ),
          Expanded(
            child: _Thumb(
              label: AppStrings.of(context).conflictTheirs,
              detail: item.incoming.cardName,
              image: MemoryImage(item.incoming.front),
            ),
          ),
        ],
      ),
      _Choice(
        key: ForgeKeys.conflictChoice(name, ConflictChoice.rename.name),
        selected: choice == ConflictChoice.rename,
        title: AppStrings.of(context).conflictRenameTitle,
        hint: AppStrings.of(context).conflictRenameHint,
        onTap: () => choose(ConflictChoice.rename),
        below: choice != ConflictChoice.rename
            ? null
            : _NameField(
                design: name,
                controller: controller,
                error: _errorText(name, errors[name]),
              ),
      ),
      _Choice(
        key: ForgeKeys.conflictChoice(name, ConflictChoice.replace.name),
        selected: choice == ConflictChoice.replace,
        title: AppStrings.of(context).conflictReplaceTitle,
        hint: AppStrings.of(context).conflictReplaceHint(name),
        onTap: () => choose(ConflictChoice.replace),
      ),
      _Choice(
        key: ForgeKeys.conflictChoice(name, ConflictChoice.keepMine.name),
        selected: choice == ConflictChoice.keepMine,
        title: AppStrings.of(context).conflictKeepTitle,
        hint: impossible
            ? AppStrings.of(context)
                  .conflictKeepImpossible(item.existing!.cardName)
            : AppStrings.of(context).conflictKeepHint,
        onTap: impossible ? null : () => choose(ConflictChoice.keepMine),
      ),
    ];
  }

  Widget _applyAllRow(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 8,
      children: [
        Text(
          AppStrings.of(context).conflictApplyAll,
          style: ForgeText.ui(
            ForgeSize.body,
            color: c.fg1,
            weight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        for (final (choice, label) in [
          (ConflictChoice.rename, AppStrings.of(context).conflictRenameShort),
          (ConflictChoice.replace, AppStrings.of(context).conflictReplaceShort),
          (ConflictChoice.keepMine, AppStrings.of(context).conflictKeepTitle),
        ])
          ForgeSecondaryButton(
            key: ForgeKeys.conflictApplyAll(choice.name),
            label: label,
            onPressed: () => _applyAll(choice),
          ),
      ],
    );
  }
}

/// Vignette 64 × 89 et ses deux lignes.
class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.label,
    required this.detail,
    required this.image,
  });

  final String label;
  final String detail;
  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 12,
      children: [
        Container(
          width: 64,
          height: 89,
          decoration: BoxDecoration(
            color: c.sf2,
            border: Border.all(color: c.bd),
          ),
          child: Image(
            image: image,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                label,
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
              Text(
                detail,
                style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Un choix : pastille, titre en 700, explication ; désactivé : barré.
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.selected,
    required this.title,
    required this.hint,
    required this.onTap,
    this.below,
  });

  final bool selected;
  final String title;
  final String hint;
  final VoidCallback? onTap;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final off = onTap == null;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? c.sf : Colors.transparent,
          border: Border.all(
            color: selected ? c.fg1 : c.bd,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Icon(
              selected ? ForgeIcons.checkCircle : ForgeIcons.circle,
              size: 16,
              color: off ? c.fg4 : c.fg1,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  Text(
                    title,
                    style:
                        ForgeText.ui(
                          ForgeSize.body,
                          color: off ? c.fg4 : c.fg1,
                          weight: FontWeight.w700,
                        ).copyWith(
                          decoration: off ? TextDecoration.lineThrough : null,
                        ),
                  ),
                  Text(
                    hint,
                    style: ForgeText.ui(
                      ForgeSize.caption,
                      color: off ? c.er : c.fg3,
                    ),
                  ),
                  ?below,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Nouveau nom », erreur dessous, puis « La decklist importée suivra : … ».
class _NameField extends StatelessWidget {
  const _NameField({
    required this.design,
    required this.controller,
    required this.error,
  });

  final String design;
  final TextEditingController controller;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          TextField(
            key: ForgeKeys.conflictName(design),
            controller: controller,
            style: ForgeText.ui(ForgeSize.body, color: c.fg1),
            decoration: InputDecoration(
              labelText: AppStrings.of(context).conflictNewNameLabel,
              errorText: error,
              isDense: true,
              border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
            ),
          ),
          if (error == null)
            Text(
              AppStrings.of(context)
                  .conflictRenameFollows(controller.text.trim()),
              style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
            ),
        ],
      ),
    );
  }
}

/// Plusieurs conflits : une ligne par design, segmenté à trois positions.
class _ConflictRow extends StatelessWidget {
  const _ConflictRow({
    required this.item,
    required this.choice,
    required this.name,
    required this.error,
    required this.keepImpossible,
    required this.thumbnailImage,
    required this.onChoice,
  });

  final DesignImportItem item;
  final ConflictChoice choice;
  final TextEditingController name;
  final String? error;
  final bool keepImpossible;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<ConflictChoice> onChoice;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final design = item.incoming.name;
    Widget thumb(ImageProvider image) => Container(
      width: 40,
      height: 56,
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border.all(color: c.bd),
      ),
      child: Image(
        image: image,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              thumb(thumbnailImage(Uri.file(item.existing!.frontPath))),
              thumb(MemoryImage(item.incoming.front)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      design,
                      style: ForgeText.ui(
                        ForgeSize.body,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      keepImpossible
                          ? AppStrings.of(context)
                                .conflictKeepImpossible(item.existing!.cardName)
                          : item.incoming.cardName,
                      style: ForgeText.ui(
                        ForgeSize.caption,
                        color: keepImpossible ? c.er : c.fg3,
                      ),
                    ),
                  ],
                ),
              ),
              SegmentedButton<ConflictChoice>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ConflictChoice.rename,
                    label: Text(
                      AppStrings.of(context).conflictRenameShort,
                      key: ForgeKeys.conflictChoice(
                        design,
                        ConflictChoice.rename.name,
                      ),
                    ),
                  ),
                  ButtonSegment(
                    value: ConflictChoice.replace,
                    label: Text(
                      AppStrings.of(context).conflictReplaceShort,
                      key: ForgeKeys.conflictChoice(
                        design,
                        ConflictChoice.replace.name,
                      ),
                    ),
                  ),
                  ButtonSegment(
                    value: ConflictChoice.keepMine,
                    enabled: !keepImpossible,
                    label: Text(
                      AppStrings.of(context).conflictKeepTitle,
                      key: ForgeKeys.conflictChoice(
                        design,
                        ConflictChoice.keepMine.name,
                      ),
                    ),
                  ),
                ],
                selected: {choice},
                onSelectionChanged: (s) => onChoice(s.single),
                style: SegmentedButton.styleFrom(
                  shape: const RoundedRectangleBorder(),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          if (choice == ConflictChoice.rename)
            _NameField(design: design, controller: name, error: error),
        ],
      ),
    );
  }
}
