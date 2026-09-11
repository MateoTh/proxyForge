import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Case 18 × 18 : `pr` + coche blanche 12 cochée, `sf` / `hl` sinon. Visuel
/// figé pour les jetons (FT-022) ; réutilisé tel quel dans une ligne de
/// réglage (FT-043) — seul l'enrobage (zone de clic, position) change selon
/// le contexte.
class ForgeCheckboxIndicator extends StatelessWidget {
  const ForgeCheckboxIndicator({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked ? c.pr : c.sf,
        border: checked ? null : Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(4),
      ),
      child: checked
          ? const Icon(ForgeIcons.check, size: 12, color: Colors.white)
          : null,
    );
  }
}

/// Ligne de réglage à cocher (FT-043) : case + libellé, toute la ligne
/// cliquable.
class SettingsCheckboxRow extends StatelessWidget {
  const SettingsCheckboxRow({
    super.key,
    required this.checked,
    required this.label,
    required this.onChanged,
  });

  final bool checked;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!checked),
      child: Row(
        spacing: 8,
        children: [
          ForgeCheckboxIndicator(checked: checked),
          Text(label, style: ForgeText.ui(13, color: c.fg2)),
        ],
      ),
    );
  }
}
