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
        border: Border.all(color: c.bd),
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
      key: MobileKeys.stepRow(step.step),
      padding: const EdgeInsets.all(16),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      mobileStepTitle(step.step),
                      style: ForgeText.ui(
                        15,
                        color: _labelColor(c),
                        weight: FontWeight.w700,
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
                    // FT-091 : couleurs et rayon 0 du thème de progression.
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
