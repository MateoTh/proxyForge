import '../../../../app/app_info.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/ports/page_renderer.dart';
import '../cubit/forge_cubit.dart';
import '../cubit/forge_state.dart';
import '../motion/phase_motion.dart';
import '../theme/forge_colors.dart';
import '../widgets/card_search_field.dart';
import '../widgets/game_scope.dart';
import '../widgets/card_tile.dart' show ThumbnailImage, cardThumbnail;
import 'screens/mobile_done_screen.dart';
import 'screens/mobile_home_screen.dart';
import 'screens/mobile_preview_screen.dart';
import 'screens/mobile_running_screen.dart';
import 'screens/mobile_settings_screen.dart';

/// Page mobile (FT-044) : une pile d'écrans choisie par `ForgePhase`, le
/// même `ForgeCubit` que le desktop. Repos : « Visualiser les cartes » ouvre
/// l'Aperçu, « Forger » lance la forge (FT-049) ; la ligne Jetons ouvre
/// l'écran Jetons autonome ; Terminé (FT-046) partage le PDF et copie la
/// decklist réécrite.
class MobileForgePage extends StatelessWidget {
  const MobileForgePage({
    super.key,
    this.thumbnailImage = _networkThumbnail,
    this.pageRenderer,
    this.onHome,
    this.isWeb = kIsWeb,
  });

  /// Vignettes de l'Aperçu (CDN Scryfall) ; injectable pour les tests.
  final ThumbnailImage thumbnailImage;

  /// Rendu des pages à Terminé (FT-046) ; `null` : squelettes seuls.
  final PageRenderer? pageRenderer;

  /// FT-070 : retour du Repos vers l'Accueil ; `null` : pas d'Accueil.
  final VoidCallback? onHome;

  /// FT-086 : dans un navigateur, le Terminé télécharge au lieu de partager.
  final bool isWeb;

  static ImageProvider _networkThumbnail(Uri url) => cardThumbnail(url);

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return BlocBuilder<ForgeCubit, ForgeState>(
      builder: (context, state) {
        final cubit = context.read<ForgeCubit>();
        return Scaffold(
          backgroundColor: c.bg,
          resizeToAvoidBottomInset: true,
          body: SafeArea(bottom: false, child: _screen(context, state, cubit)),
        );
      },
    );
  }

  Widget _screen(BuildContext context, ForgeState state, ForgeCubit cubit) {
    // FT-047 : les Réglages sont une page plein écran qui remplace l'écran
    // de phase tant qu'ils sont ouverts (jamais pendant un run : le Cubit
    // refuse `openSettings` en `running`).
    if (state.settingsOpen) {
      return MobileSettingsScreen(
        state: state,
        onBack: cubit.closeSettings,
        onPaper: cubit.setPaper,
        onLayout: cubit.selectLayout,
        onPreferredLanguage: cubit.setPreferredLanguage,
        onDisplayLanguage: cubit.setDisplayLanguage,
        onBleed: cubit.setBleed,
        onDuplex: cubit.setDuplex,
        onCutLayout: cubit.setCutLayout,
        onCardMarks: cubit.setCardMarks,
        onCardMarkPlacement: cubit.setCardMarkPlacement,
        onCardMarkLength: cubit.setCardMarkLength,
        onCardMarkWidth: cubit.setCardMarkWidth,
        onCardMarkColor: cubit.setCardMarkColor,
        onTwoSided: cubit.setTwoSided,
        onCutMarks: cubit.setCutMarks,
        onColorPreset: cubit.setColorPreset,
        onBackPreset: cubit.chooseBackPreset,
        onBackImage: cubit.chooseBackImage,
        onClearBack: cubit.clearBackImage,
        onClearCache: cubit.clearCache,
        onCalibrate: cubit.buildCalibrationSheet,
        // FT-132 : « À propos » et les licences, comme sur grand écran.
        onShowLicenses: () => showLicensePage(
          context: context,
          applicationName: appName,
          applicationVersion: '$appVersion (build $appBuild)',
          applicationLegalese: appCopyright,
        ),
        thumbnailImage: thumbnailImage,
        isWeb: isWeb,
      );
    }
    // FT-128 (MA13) : le corps de l'écran glisse d'une phase à l'autre ;
    // barre et pied de chaque écran restent en place (P15).
    return PhaseMotion(
      phase: state.phase,
      child: _phaseScreen(context, state, cubit),
    );
  }

  Widget _phaseScreen(
    BuildContext context,
    ForgeState state,
    ForgeCubit cubit,
  ) {
    switch (state.phase) {
      case ForgePhase.idle:
      case ForgePhase.failed:
        return MobileHomeScreen(
          state: state,
          onText: cubit.pasteText,
          onForge: cubit.forge,
          onPreview: cubit.openPreview,
          onSettings: cubit.openSettings,
          onRetry: cubit.retry,
          onEdit: cubit.editAfterFailure,
          onHome: onHome,
          isWeb: isWeb,
          thumbnailImage: thumbnailImage,
          onPickFile: cubit.pickFile,
          firstPrintings: cubit.firstPrintings,
          search: GameScope.cardSearchOf(context)
              ? CardSearchActions.of(cubit)
              : null,
        );
      case ForgePhase.running:
        return MobileRunningScreen(
          state: state,
          onCancel: cubit.cancel,
          thumbnailImage: thumbnailImage,
        );
      case ForgePhase.preview:
        // FT-103 : les jetons sont dans l'Aperçu (MB11), plus d'écran à part.
        return MobilePreviewScreen(
          state: state,
          thumbnailImage: thumbnailImage,
          onBack: cubit.closePreview,
          // FT-126 : une tuile s'ouvre sur son premier exemplaire.
          onOpen: cubit.openFirstCopy,
          onForge: cubit.forge,
          onCloseCard: cubit.closeCard,
          onSelect: cubit.selectVariant,
          onRetry: cubit.retryPrintings,
          onUndo: cubit.undoPreview,
          onDismissUndo: cubit.dismissUndo,
        );
      case ForgePhase.done:
        return MobileDoneScreen(
          state: state,
          thumbnailImage: thumbnailImage,
          onSharePdf: cubit.sharePdf,
          onDownloadPdf: cubit.downloadPdfs,
          onNewDecklist: cubit.newDecklist,
          isWeb: isWeb,
        );
    }
  }
}
