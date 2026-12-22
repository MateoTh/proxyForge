import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/models/print_settings.dart';
import '../forge_buttons.dart';
import 'layout_keys.dart';

/// FT-137 (ED6b) : supprimer la perso en cours demande confirmation ; une
/// autre se supprime tout de suite (toast « Annuler », ED6c). Rend vrai s'il
/// faut supprimer.
Future<bool> confirmDeleteLayout(
  BuildContext context,
  PrintSettings print,
  String id,
) async {
  final layout = print.activeLayout;
  if (layout == null || layout.id != id) return true;
  final s = AppStrings.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(s.deleteLayoutTitle),
      content: Text(
        s.deleteCurrentLayoutBody(
          layout.name,
          s.cutLayoutLabel(CutLayout.guillotine),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(s.layoutCancel),
        ),
        ForgeDestructiveButton(
          key: LayoutKeys.confirmDelete,
          label: s.layoutDelete,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}
