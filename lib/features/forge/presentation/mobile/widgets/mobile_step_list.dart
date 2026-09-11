import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';

/// Étapes du run sur mobile (maquette En cours) : **sans l'upscale** (jamais
/// exécuté sur mobile), icône 20, titre 15/500, détail mono 12 sous le
/// titre, barre 4 px pour l'étape en cours.
class MobileStepList extends StatelessWidget {
  const MobileStepList({super.key, required this.steps});

  final List<StepProgress> steps;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final visible = steps.where((s) => s.step != ForgeStep.upscale).toList();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (final (i, step) in visible.indexed)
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
      key: MobileKeys.stepRow(step.step),
      padding: const EdgeInsets.all(16),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      mobileStepTitle(step.step),
                      style: ForgeText.ui(
                        15,
                        color: todo ? c.fg4 : c.fg1,
                        weight: FontWeight.w500,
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
                    key: MobileKeys.stepBar(step.step),
                    value: step.fraction,
                    minHeight: 4,
                    backgroundColor: c.hl,
                    color: c.pr,
                    borderRadius: BorderRadius.circular(9999),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
