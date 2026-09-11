import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/brand.dart';
import '../mobile_keys.dart';

/// Barre de titre mobile (maquette : 52 px, `padding 0 6 0 16`, `gap 9`) :
/// marque 24, wordmark 17/600, engrenage 44 × 44 radius 12.
class MobileTopBar extends StatelessWidget {
  const MobileTopBar({super.key, required this.onSettings});

  /// `null` : engrenage affiché mais inerte.
  final VoidCallback? onSettings;

  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 6),
        child: Row(
          spacing: 9,
          children: [
            const ProxyforgeMark(size: 24),
            Text(
              'proxyforge',
              style: ForgeText.ui(
                17,
                color: c.fg1,
                weight: FontWeight.w600,
              ).copyWith(letterSpacing: -0.02 * 17),
            ),
            const Spacer(),
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: MobileKeys.settingsButton,
                onPressed: onSettings,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  foregroundColor: c.fg3,
                  disabledForegroundColor: c.fg3,
                ),
                icon: const Icon(ForgeIcons.gear, size: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
