import 'package:flutter/widgets.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Ton d'une [ForgeChip] (charte `.chip`, `.chip.inv`, `.chip.wa`).
enum ForgeChipTone { plain, inv, warn }

/// Puce de la charte (FT-099) : mono `caption`, hauteur 18, marges 5.
/// `plain` : fond `sf2` ; `inv` : fond `fg1`, texte `bg` ; `warn` : filet et
/// texte `wa`, sans fond. Icône facultative avant le libellé.
class ForgeChip extends StatelessWidget {
  const ForgeChip(
    this.label, {
    super.key,
    this.tone = ForgeChipTone.plain,
    this.icon,
  });

  final String label;
  final ForgeChipTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final (fill, ink) = switch (tone) {
      ForgeChipTone.plain => (c.sf2, c.fg1),
      ForgeChipTone.inv => (c.fg1, c.bg),
      ForgeChipTone.warn => (null, c.wa),
    };
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: fill,
        border: tone == ForgeChipTone.warn ? Border.all(color: c.wa) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon case final icon?) Icon(icon, size: 12, color: ink),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.mono(
                ForgeSize.caption,
                color: ink,
              ).copyWith(height: 1),
            ),
          ),
        ],
      ),
    );
  }
}
