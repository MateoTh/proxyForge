import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/brand.dart';
import '../widgets/forge_buttons.dart';

/// FT-089 : barre de l'app web (≥ 720 px, toutes les phases), à la place de
/// `BrandBar` : marque à gauche, « Réglages » à droite (FT-094 : plus de
/// « Comment ça marche »).
class WebAppBar extends StatelessWidget {
  const WebAppBar({
    super.key = ForgeKeys.webAppBar,
    required this.padX,
    required this.onSettings,
  });

  static const double height = 60;

  final double padX;

  /// `null` → désactivé (run, vue grande carte, cadrage).
  final VoidCallback? onSettings;

  /// Marges de la page : 40 au-delà de 900 px de large, sinon 28.
  static double padFor(double width) => width > 900 ? 40 : 28;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: height,
      color: c.bg,
      padding: EdgeInsets.symmetric(horizontal: padX),
      child: Row(
        children: [
          const ProxyforgeMark(size: 24),
          const SizedBox(width: 10),
          Text(
            'proxyforge',
            style: ForgeText.ui(
              17,
              color: c.fg1,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: -0.02 * 17),
          ),
          const Spacer(),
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
