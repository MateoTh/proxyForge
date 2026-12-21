import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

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
    this.homeButton = false,
    this.onHome,
  });

  /// FT-129 : la marque (logo et « proxyforge ») est un bouton « Revenir à
  /// l'accueil » ; `false` : marque nue (accueil, comme avant FT-129).
  final bool homeButton;

  /// FT-129 : retour à l'accueil ; `null` → bouton désactivé (run, vue
  /// grande carte, cadrage). Sans effet si [homeButton] est faux.
  final VoidCallback? onHome;

  /// FT-129 : hauteur de la zone cliquable de la marque, centrée dans la
  /// barre (la marque ne bouge pas).
  static const double homeTarget = 44;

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

  /// FT-129 : la marque en bouton — sans fond ni filet, aucun effet au
  /// survol (curseur main seul), le surlignage `hl` à 50 % des boutons de
  /// la barre au focus clavier seulement ; lue « Revenir à l'accueil ».
  Widget _homeButton(BuildContext context, ForgeColors c, Widget brand) =>
      Semantics(
        container: true,
        button: true,
        enabled: onHome != null,
        label: AppStrings.of(context).homeButtonLabel,
        child: InkWell(
          key: ForgeKeys.webHome,
          onTap: onHome,
          canRequestFocus: onHome != null,
          // Main au survol, explicitement : le curseur par défaut d'`InkWell`
          // reste la flèche sur desktop.
          mouseCursor: onHome != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          overlayColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.focused)
                ? c.hl.withValues(alpha: .5)
                : Colors.transparent,
          ),
          child: SizedBox(
            height: homeTarget,
            child: ExcludeSemantics(child: brand),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final brand = Row(
      mainAxisSize: MainAxisSize.min,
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
      ],
    );
    return Container(
      height: height,
      padding: EdgeInsets.only(left: padLeft ?? padX, right: padRight ?? padX),
      child: Row(
        children: [
          if (homeButton) _homeButton(context, c, brand) else brand,
          const Spacer(),
          if (onWindowsDownload case final open?) ...[
            Tooltip(
              message: AppStrings.of(context).windowsDownloadTooltip,
              child: ColoredBox(
                color: c.bg,
                child: ForgeSecondaryButton.flat(
                  key: ForgeKeys.webWindowsDownload,
                  label: AppStrings.of(context).windowsDownloadLabel,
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
              label: AppStrings.of(context).settingsTitle,
              icon: ForgeIcons.gear,
              onPressed: onSettings,
            ),
          ),
        ],
      ),
    );
  }
}
