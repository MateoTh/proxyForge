import 'package:flutter/cupertino.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';

/// Ligne 52 avec interrupteur (maquette rangée 10 : `padding 0 16`, piste
/// 51 × 31 ; FT-091 : à l'encre, piste `fg1` / `bd`, pouce `bg`).
class MobileSwitchRow extends StatelessWidget {
  const MobileSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.switchKey,
  });

  final String label;
  final bool value;

  /// `null` : inerte.
  final ValueChanged<bool>? onChanged;
  final Key? switchKey;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(15, color: c.fg1),
              ),
            ),
            CupertinoSwitch(
              key: switchKey,
              value: value,
              onChanged: onChanged,
              activeTrackColor: c.fg1,
              inactiveTrackColor: c.bd,
              thumbColor: c.bg,
            ),
          ],
        ),
      ),
    );
  }
}
