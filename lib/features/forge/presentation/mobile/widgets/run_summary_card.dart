import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';

/// Formulaire replié pendant le run (maquette En cours) : icône fichier, nom
/// mono 14/500, détail 13 `fg3`, chevron décoratif.
class RunSummaryCard extends StatelessWidget {
  const RunSummaryCard({super.key, required this.state});

  final ForgeState state;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final summary = state.summary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 12,
        children: [
          Icon(ForgeIcons.fileText, size: 20, color: c.fg3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  inputDisplayName(state.input),
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(
                    14,
                    color: c.fg1,
                    weight: FontWeight.w500,
                  ),
                ),
                if (summary != null)
                  Text(
                    runSummaryDetail(summary, state.settings),
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(13, color: c.fg3),
                  ),
              ],
            ),
          ),
          Icon(ForgeIcons.chevDown, size: 20, color: c.fg4),
        ],
      ),
    );
  }
}
