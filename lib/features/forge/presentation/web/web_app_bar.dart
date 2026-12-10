import 'package:flutter/material.dart';

import 'web_formats.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/brand.dart';
import '../widgets/forge_buttons.dart';

/// FT-089 : barre de l'app web (≥ 720 px, toutes les phases) ; FT-107 : la
/// barre du desktop aussi, à la place de la barre de titre de 38. Marque à
/// gauche, « Réglages » à droite (FT-094 : plus de « Comment ça marche »). FT-105 : 64 de haut, transparente (les traits de
/// l'accueil passent dessous), logo 28 et « proxyforge » en `title` gras ;
/// « Réglages » garde un fond `bg`.
class WebAppBar extends StatelessWidget {
  const WebAppBar({
    super.key = ForgeKeys.webAppBar,
    required this.padX,
    required this.onSettings,
    this.padLeft,
    this.padRight,
    this.onWindowsDownload,
  });

  /// FT-111 : marge droite propre (composition décalée sur grand écran).
  final double? padRight;

  /// FT-110 : « Version Windows » (web large seulement) ; `null` : absent.
  /// Toujours actif, même pendant un run.
  final VoidCallback? onWindowsDownload;

  /// FT-107 : marge gauche propre (macOS : 80, place des pastilles).
  final double? padLeft;

  /// Marge gauche sous macOS : les pastilles de la fenêtre.
  static const double macPadLeft = 80;

  static const double height = 64;

  final double padX;

  /// `null` → désactivé (run, vue grande carte, cadrage).
  final VoidCallback? onSettings;

  /// Marges de la page : 48 au-delà de 900 px de large, sinon 28.
  static double padFor(double width) => width > 900 ? 48 : 28;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: height,
      padding: EdgeInsets.only(left: padLeft ?? padX, right: padRight ?? padX),
      child: Row(
        children: [
          const ProxyforgeMark(size: 28),
          const SizedBox(width: 10),
          Text(
            'proxyforge',
            style: ForgeText.ui(
              ForgeSize.title,
              color: c.fg1,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: -0.01 * ForgeSize.title),
          ),
          const Spacer(),
          if (onWindowsDownload case final open?) ...[
            Tooltip(
              message: windowsDownloadTooltip,
              child: ColoredBox(
                color: c.bg,
                child: ForgeSecondaryButton.flat(
                  key: ForgeKeys.webWindowsDownload,
                  label: windowsDownloadLabel,
                  icon: ForgeIcons.download,
                  onPressed: open,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          ColoredBox(
            color: c.bg,
            child: ForgeSecondaryButton.flat(
              key: ForgeKeys.webSettings,
              label: 'Réglages',
              icon: ForgeIcons.gear,
              onPressed: onSettings,
            ),
          ),
        ],
      ),
    );
  }
}
