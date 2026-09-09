import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'warnings_panel.dart';

/// Barre repliée « Avertissements (n) — résumé » ; au clic, le panneau
/// d'avertissements FT-002 déplié prend sa place ; son en-tête replie.
class WarningsBar extends StatefulWidget {
  /// Hauteur repliée ; l'Aperçu la réserve même sans avertissement (FT-028).
  static const double collapsedHeight = 40;

  const WarningsBar({super.key, required this.warnings});

  final ForgeWarnings warnings;

  @override
  State<WarningsBar> createState() => _WarningsBarState();
}

class _WarningsBarState extends State<WarningsBar> {
  bool _expanded = false;

  @override
  void didUpdateWidget(WarningsBar old) {
    super.didUpdateWidget(old);
    if (old.warnings != widget.warnings) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final w = widget.warnings;
    if (_expanded) {
      return WarningsPanel(
        warnings: w,
        onHeaderTap: () => setState(() => _expanded = false),
      );
    }
    return InkWell(
      onTap: () => setState(() => _expanded = true),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: WarningsBar.collapsedHeight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.sf,
          border: Border.all(color: c.hl),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          spacing: 10,
          children: [
            Icon(ForgeIcons.alert, size: 16, color: c.wa),
            Text(
              'Avertissements',
              style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
            ),
            Text('(${w.count})', style: ForgeText.mono(12, color: c.fg4)),
            Flexible(
              child: Text(
                '— ${warningsSummary(unrecognized: w.unrecognized.length, notFound: w.notFound.length, freeSlots: w.sheetFill?.free ?? 0)}',
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg3),
              ),
            ),
            const Spacer(),
            Icon(ForgeIcons.chevDown, size: 16, color: c.fg4),
          ],
        ),
      ),
    );
  }
}
