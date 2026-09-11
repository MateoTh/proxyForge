import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../widgets/mobile_step_list.dart';
import '../widgets/mobile_top_bar.dart';
import '../widgets/progress_band.dart';
import '../widgets/run_summary_card.dart';

/// En cours (maquette rangée 4) : résumé replié, étapes (sans upscale), aide,
/// bandeau de progression persistant avec « Annuler ».
class MobileRunningScreen extends StatelessWidget {
  const MobileRunningScreen({
    super.key,
    required this.state,
    required this.onCancel,
    required this.onSettings,
  });

  final ForgeState state;
  final VoidCallback onCancel;
  final VoidCallback? onSettings;

  /// Étape du bandeau : celle en cours, sinon la dernière commencée.
  StepProgress? get _current {
    final steps = state.steps.where((s) => s.step != ForgeStep.upscale);
    if (steps.isEmpty) return null;
    return steps.where((s) => s.status == StepStatus.active).firstOrNull ??
        steps.where((s) => s.status != StepStatus.todo).lastOrNull ??
        steps.first;
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final current = _current;
    return Column(
      children: [
        MobileTopBar(onSettings: onSettings),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                RunSummaryCard(state: state),
                MobileStepList(steps: state.steps),
                Text(
                  mobileRunningHelp,
                  style: ForgeText.ui(13, color: c.fg4, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        if (current != null) ProgressBand(step: current, onCancel: onCancel),
      ],
    );
  }
}
