import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';

/// Groupe de lignes de réglage (maquette rangée 10) : bordure `hl`, radius
/// 12, fond `sf`, séparateur `hl` entre les lignes.
class MobileRowGroup extends StatelessWidget {
  const MobileRowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.hl),
            child,
          ],
        ],
      ),
    );
  }
}

/// Ligne de navigation 52 px : icône 20 `fg3`, libellé 15 `fg1`, valeur 14
/// `fg3`, chevron 20 `fg4` ; `padding 0 12 0 16`, `gap 12`.
class MobileNavRow extends StatelessWidget {
  const MobileNavRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;

  /// `null` : ligne affichée mais inerte.
  final VoidCallback? onTap;

  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 12),
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, size: 20, color: c.fg3),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(15, color: c.fg1),
                ),
              ),
              Text(value, style: ForgeText.ui(14, color: c.fg3)),
              Icon(Icons.chevron_right, size: 20, color: c.fg4),
            ],
          ),
        ),
      ),
    );
  }
}
