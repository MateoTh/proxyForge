import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Formulaire replié pendant et après le run : « nom — N lignes, M cartes ·
/// ×S · modèle ».
class RunSummaryBar extends StatelessWidget {
  const RunSummaryBar({
    super.key,
    required this.state,
    this.summary,
    this.showChevron = true,
    this.tokenCount = 0,
    this.progress,
    this.trailing,
  });

  final ForgeState state;

  /// Résumé à afficher ; par défaut celui du run (`state.summary`).
  final RunSummary? summary;

  /// Absent en Aperçu (maquette FT-009).
  final bool showChevron;

  /// Exemplaires de jetons cochés (FT-022) : ` · 6 jetons` après les cartes.
  final int tokenCount;

  /// Recherche des langues en cours (FT-079) : ` · Français 34 / 83`.
  final LanguageProgress? progress;

  /// Après la méta de droite (FT-060 : interrupteur de l'Aperçu).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final summary = this.summary ?? state.summary;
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
          // Le détail prend l'espace libre et s'ellipse au besoin ; la méta
          // de droite garde sa largeur (elle porte la sortie, FT-012).
          if (summary != null)
            Expanded(
              child: Text(
                '— ${parseDetail(summary.lineCount, summary.cardCount)}'
                '${tokenCountSuffix(tokenCount)}'
                '${progress == null ? '' : ' · ${languageProgressLabel(progress!.language, progress!.done, progress!.total)}'}',
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg3),
              ),
            )
          else
            const Spacer(),
          Text(
            settingsSummary(state.settings),
            style: ForgeText.mono(12, color: c.fg4),
          ),
          if (trailing case final trailing?) Flexible(child: trailing),
          if (showChevron) Icon(ForgeIcons.chevDown, size: 16, color: c.fg4),
        ],
      ),
    );
  }
}
