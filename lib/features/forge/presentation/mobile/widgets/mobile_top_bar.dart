import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../../widgets/brand.dart';
import '../mobile_keys.dart';

/// Barre de titre mobile (FT-101, `refs/maquette` page 6) : hauteur 56,
/// boutons 44 × 44 en `fg1`, titre `title` gras.
///
/// - Sans [onBack] ni [title] : marque 24 + « proxyforge », sans filet (MB1).
/// - Avec [onBack] : chevron puis [title] (MB2).
/// - [title] seul : le titre après 16 de marge (MB3, MB4).
///
/// Dès qu'elle porte un titre, un filet `bd` la ferme en bas.
class MobileTopBar extends StatelessWidget {
  const MobileTopBar({
    super.key,
    required this.onSettings,
    this.onBack,
    this.title,
    this.showSettings = true,
    this.backKey = MobileKeys.homeBack,
  });

  /// Clé du chevron retour (FT-103 : `settingsBack` dans les Réglages).
  final Key backKey;

  /// `null` : engrenage affiché mais inerte.
  final VoidCallback? onSettings;

  /// Retour vers l'Accueil.
  final VoidCallback? onBack;

  final String? title;

  /// `false` : pas d'engrenage.
  final bool showSettings;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final back = onBack;
    final title = this.title;
    final brand = back == null && title == null;
    final titleStyle = ForgeText.ui(
      ForgeSize.title,
      color: c.fg1,
      weight: FontWeight.w700,
    ).copyWith(letterSpacing: -0.01 * ForgeSize.title);
    final row = Padding(
      padding: EdgeInsets.only(
        left: back == null ? 16 : 6,
        right: showSettings ? 6 : 16,
      ),
      child: Row(
        spacing: brand ? 10 : 4,
        children: [
          if (brand) const ProxyforgeMark(size: 24),
          if (back != null)
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: backKey,
                onPressed: back,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  shape: const RoundedRectangleBorder(),
                ),
                icon: Icon(Icons.chevron_left, size: 26, color: c.fg1),
              ),
            ),
          Expanded(
            child: Text(
              brand ? 'proxyforge' : title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: titleStyle,
            ),
          ),
          if (showSettings)
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: MobileKeys.settingsButton,
                onPressed: onSettings,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  shape: const RoundedRectangleBorder(),
                  foregroundColor: c.fg1,
                  disabledForegroundColor: c.fg1,
                ),
                icon: const Icon(ForgeIcons.gear, size: 22),
              ),
            ),
        ],
      ),
    );
    return SizedBox(
      height: height,
      child: brand
          ? row
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.bd)),
              ),
              child: row,
            ),
    );
  }
}
