import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/brand.dart';
import '../widgets/forge_buttons.dart';
import 'web_formats.dart';

/// FT-089 : barre de l'app web (≥ 720 px, toutes les phases), à la place de
/// `BrandBar` : marque à gauche, « Comment ça marche » et « Réglages » à
/// droite.
class WebAppBar extends StatelessWidget {
  const WebAppBar({
    super.key = ForgeKeys.webAppBar,
    required this.padX,
    required this.onSettings,
    this.onHowItWorks,
  });

  static const double height = 60;

  final double padX;

  /// `null` → désactivé (run, vue grande carte, cadrage).
  final VoidCallback? onSettings;

  /// `null` → lien absent (affiché sur l'accueil vide seulement).
  final VoidCallback? onHowItWorks;

  /// Marges de la page : 40 au-delà de 900 px de large, sinon 28.
  static double padFor(double width) => width > 900 ? 40 : 28;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final how = onHowItWorks;
    return Container(
      height: height,
      color: c.bg,
      padding: EdgeInsets.symmetric(horizontal: padX),
      child: Row(
        children: [
          ProxyforgeMark(size: 24, cell: c.bg),
          const SizedBox(width: 10),
          Text(
            'proxyforge',
            style: ForgeText.ui(
              17,
              color: c.fg1,
              weight: FontWeight.w600,
            ).copyWith(letterSpacing: -0.02 * 17),
          ),
          const Spacer(),
          if (how != null) ...[
            TextButton(
              key: ForgeKeys.webHowItWorks,
              onPressed: how,
              style: TextButton.styleFrom(
                foregroundColor: c.fg2,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: ForgeText.ui(
                  13,
                  color: c.fg2,
                  weight: FontWeight.w500,
                ),
              ),
              child: const Text(webHowItWorksLabel),
            ),
            const SizedBox(width: 10),
          ],
          ForgeSecondaryButton(
            key: ForgeKeys.webSettings,
            label: 'Réglages',
            icon: ForgeIcons.gear,
            height: 32,
            onPressed: onSettings,
          ),
        ],
      ),
    );
  }
}
