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
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(12),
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

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final todo = step.status == StepStatus.todo;
    final active = step.status == StepStatus.active;
    final Widget icon = switch (step.status) {
      StepStatus.done ||
      StepStatus.skipped => Icon(ForgeIcons.checkCircle, size: 20, color: c.ok),
      StepStatus.active => SpinningLoader(size: 20, color: c.prt),
      StepStatus.todo => Icon(ForgeIcons.circle, size: 20, color: c.bd),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.hl)),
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
                                  color: c.fg4,
                                  weight: FontWeight.w500,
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
                                color: todo ? c.fg4 : c.fg1,
                                weight: FontWeight.w500,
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
                    backgroundColor: c.hl,
                    color: c.pr,
                    borderRadius: BorderRadius.circular(9999),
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
