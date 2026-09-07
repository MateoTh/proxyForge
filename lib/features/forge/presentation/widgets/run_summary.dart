import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Formulaire replié pendant et après le run : « nom — N lignes, M cartes ·
/// ×S · modèle ».
class RunSummaryBar extends StatelessWidget {
  const RunSummaryBar({super.key, required this.state});

  final ForgeState state;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final summary = state.summary;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(ForgeIcons.fileText, size: 16, color: c.fg3),
          Text(
            inputDisplayName(state.input),
            style: ForgeText.mono(13, color: c.fg1, weight: FontWeight.w500),
          ),
          if (summary != null)
            Text(
              '— ${parseDetail(summary.lineCount, summary.cardCount)}',
              style: ForgeText.ui(13, color: c.fg3),
            ),
          const Spacer(),
          Text(
            settingsSummary(state.settings),
            style: ForgeText.mono(12, color: c.fg4),
          ),
          Icon(ForgeIcons.chevDown, size: 16, color: c.fg4),
        ],
      ),
    );
  }
}
