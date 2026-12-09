import 'package:flutter/material.dart';

import '../cubit/forge_state.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// Les cinq étapes : icône d'état, numéro + titre, sous-texte mono, barre
/// (déterminée ou indéterminée) seulement pour l'étape en cours.
class StepList extends StatelessWidget {
  const StepList({super.key, required this.steps});

  final List<StepProgress> steps;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.bd),
      ),
      child: Column(
        children: [
          for (final (i, step) in steps.indexed)
            _StepRow(step: step, first: i == 0),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.first});

  final StepProgress step;
  final bool first;

  /// FT-091 : libellé `prt` en cours, `fg1` fait, `fg4` à venir, `fg3`
  /// sauté.
  Color _labelColor(ForgeColors c) => switch (step.status) {
    StepStatus.active => c.prt,
    StepStatus.done => c.fg1,
    StepStatus.todo => c.fg4,
    StepStatus.skipped => c.fg3,
  };

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final active = step.status == StepStatus.active;
    // FT-091 : l'étape en cours seule porte l'orange ; faite en `ok`, à
    // venir en `fg4`, sautée en `fg3` avec un tiret.
    final Widget icon = switch (step.status) {
      StepStatus.done => Icon(ForgeIcons.checkCircle, size: 20, color: c.ok),
      StepStatus.skipped => Icon(ForgeIcons.minus, size: 20, color: c.fg3),
      StepStatus.active => SpinningLoader(size: 20, color: c.pr),
      StepStatus.todo => Icon(ForgeIcons.circle, size: 20, color: c.fg4),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.bd)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: icon),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        spacing: 10,
                        children: [
                          Text(
                            '${step.number}',
                            style:
                                ForgeText.ui(
                                  14,
                                  color: c.fg3,
                                  weight: FontWeight.w700,
                                ).copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          Flexible(
                            child: Text(
                              stepTitle(step.step),
                              overflow: TextOverflow.ellipsis,
                              style: ForgeText.ui(
                                14,
                                color: _labelColor(c),
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (step.detail.isNotEmpty)
                      Text(
                        step.detail,
                        style: ForgeText.mono(12, color: c.fg3),
                      ),
                  ],
                ),
                if (active)
                  LinearProgressIndicator(
                    value: step.fraction,
                    minHeight: 4,
                    // FT-091 : couleurs et rayon 0 du thème de progression.
                  ),
                // Sous-ligne « ZIP · 71 fichiers » pendant le PDF (FT-012).
                if (step.note.isNotEmpty)
                  Row(
                    spacing: 8,
                    children: [
                      Icon(ForgeIcons.check, size: 14, color: c.ok),
                      Text(step.note, style: ForgeText.mono(12, color: c.fg3)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
