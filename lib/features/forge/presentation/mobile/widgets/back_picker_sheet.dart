import 'package:flutter/material.dart';

import '../../../domain/models/deck_entry.dart';
import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_keys.dart';
import 'mobile_rows.dart';

/// Feuille « Au dos de … » (FT-049, sémantique du panneau desktop
/// FT-022/024) : « Aucun — simple face » puis les jetons cochés pouvant
/// servir de dos, coche `pr` sur le dos courant, mention « au dos de … » si
/// déjà pris. Choisir applique et ferme.
class BackPickerSheet extends StatelessWidget {
  const BackPickerSheet({
    super.key,
    required this.preview,
    required this.front,
    required this.onClose,
    required this.onSelect,
  });

  final PreviewState preview;
  final CardKey front;
  final VoidCallback onClose;

  /// `null` : simple face.
  final void Function(CardKey? back) onSelect;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final name = preview.cardFor(front)?.name ?? '';
    final choices = preview.backChoices(front);
    final current = preview.primaryPairing(front)?.back;
    return Container(
      key: MobileKeys.backSheet,
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.bd,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        backPickerTitle(name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          17,
                          color: c.fg1,
                          weight: FontWeight.w600,
                        ).copyWith(letterSpacing: -0.01 * 17),
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        key: MobileKeys.backSheetClose,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(ForgeIcons.x, size: 22, color: c.fg3),
                        onPressed: onClose,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: MobileRowGroup(
                  children: [
                    _ChoiceRow(
                      key: MobileKeys.backSheetNone,
                      title: noBackLabel,
                      selected: current == null,
                      onTap: () => onSelect(null),
                    ),
                    for (final choice in choices)
                      _ChoiceRow(
                        key: MobileKeys.backChoice(choice.token.key),
                        title: choice.token.card.name,
                        code: choice.token.card.code,
                        note: choice.busyWith == null
                            ? null
                            : busyWithLabel(choice.busyWith!),
                        selected: choice.selected,
                        onTap: () => onSelect(choice.token.key),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.code,
    this.note,
  });

  final String title;
  final String? code;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: MobileNavRow.height),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(15, color: c.fg1),
                          ),
                        ),
                        if (code != null)
                          Text(code!, style: ForgeText.mono(12, color: c.fg4)),
                      ],
                    ),
                    if (note != null)
                      Text(note!, style: ForgeText.ui(12, color: c.fg4)),
                  ],
                ),
              ),
              if (selected) Icon(ForgeIcons.check, size: 20, color: c.pr),
            ],
          ),
        ),
      ),
    );
  }
}
