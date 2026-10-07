import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/brand.dart';
import '../mobile_keys.dart';

/// Barre de titre mobile (maquette : 52 px, `padding 0 6 0 16`, `gap 9`) :
/// marque 24, wordmark 17/600, engrenage 44 × 44 radius 12. Avec [onBack]
/// (FT-070, maquette jetons 1d) : chevron 44 × 44 `prt` puis [title],
/// `padding 0 6`, `gap 4`.
class MobileTopBar extends StatelessWidget {
  const MobileTopBar({
    super.key,
    required this.onSettings,
    this.onBack,
    this.title,
    this.showSettings = true,
  });

  /// `null` : engrenage affiché mais inerte.
  final VoidCallback? onSettings;

  /// Retour vers l'Accueil ; `null` : marque + « proxyforge ».
  final VoidCallback? onBack;

  /// Titre à côté du chevron (avec [onBack]).
  final String? title;

  /// `false` : pas d'engrenage (coquille Jetons thermiques).
  final bool showSettings;

  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final back = onBack;
    final titleStyle = ForgeText.ui(
      17,
      color: c.fg1,
      weight: FontWeight.w600,
    ).copyWith(letterSpacing: -0.02 * 17);
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(left: back == null ? 16 : 6, right: 6),
        child: Row(
          spacing: back == null ? 9 : 4,
          children: [
            if (back == null) ...[
              const ProxyforgeMark(size: 24),
              Text('proxyforge', style: titleStyle),
            ] else ...[
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  key: MobileKeys.homeBack,
                  onPressed: back,
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(Icons.chevron_left, size: 26, color: c.prt),
                ),
              ),
              Expanded(
                child: Text(
                  title ?? '',
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
            ],
            if (back == null) const Spacer(),
            if (showSettings)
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
