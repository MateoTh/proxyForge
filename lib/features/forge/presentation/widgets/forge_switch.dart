import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Interrupteur de la maquette Rendu (FT-060, artboard E) : piste 28 × 16
/// `pr` (actif) ou `bd`, pastille blanche, libellé 13 `fg2` à droite.
class ForgeSwitch extends StatelessWidget {
  const ForgeSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 28,
              height: 16,
              padding: const EdgeInsets.all(2),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? c.pr : c.bd,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg2, weight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
