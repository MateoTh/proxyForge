import 'package:flutter/material.dart';

import '../../cubit/forge_state.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';
import 'mobile_footer.dart';

/// Bandeau de progression persistant (maquette En cours, `padding 14 16 12`,
/// `gap 14`) : titre de l'étape 14/600, détail mono 12 sans parenthèse,
/// barre 4 px (indéterminée si `fraction == null`), « Annuler » 40 px.
class ProgressBand extends StatelessWidget {
  const ProgressBand({super.key, required this.step, required this.onCancel});

  final StepProgress step;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MobileFooter(
      key: MobileKeys.band,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: 10,
                  children: [
                    // Titre prioritaire (maquette : `nowrap`) ; les deux
                    // s'ellipsent plutôt que de déborder si l'écran est étroit.
                    Expanded(
                      child: Text(
                        mobileStepTitle(step.step),
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(
                          14,
                          color: c.fg1,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      bandDetail(step.detail),
                      style: ForgeText.mono(12, color: c.fg3),
                    ),
                  ],
                ),
                LinearProgressIndicator(
                  key: MobileKeys.bandBar,
                  value: step.fraction,
                  minHeight: 4,
                  backgroundColor: c.hl,
                  color: c.pr,
                  borderRadius: BorderRadius.circular(9999),
                ),
              ],
            ),
          ),
          MobileSecondaryButton(
            key: MobileKeys.cancelButton,
            label: cancelLabel,
            height: 40,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}
