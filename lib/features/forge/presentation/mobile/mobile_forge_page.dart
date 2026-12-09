import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/print_settings.dart';
import '../../domain/ports/page_renderer.dart';
import '../cubit/forge_cubit.dart';
import '../cubit/forge_state.dart';
import '../theme/forge_colors.dart';
import '../widgets/card_tile.dart' show ThumbnailImage, cardThumbnail;
import 'screens/mobile_done_screen.dart';
import 'screens/mobile_home_screen.dart';
import 'screens/mobile_preview_screen.dart';
import 'screens/mobile_running_screen.dart';
import 'screens/mobile_settings_screen.dart';
import 'screens/mobile_tokens_screen.dart';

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
          body: SafeArea(bottom: false, child: _screen(state, cubit)),
        );
      },
    );
  }

  Widget _screen(ForgeState state, ForgeCubit cubit) {
    // FT-047 : les Réglages sont une page plein écran qui remplace l'écran
    // de phase tant qu'ils sont ouverts (jamais pendant un run : le Cubit
    // refuse `openSettings` en `running`).
    if (state.settingsOpen) {
      return MobileSettingsScreen(
        state: state,
        onBack: cubit.closeSettings,
        onPaper: cubit.setPaper,
        onPreferredLanguage: cubit.setPreferredLanguage,
        onBleed: cubit.setBleed,
        onDuplex: cubit.setDuplex,
        onCutLayout: cubit.setCutLayout,
        onCardMarks: cubit.setCardMarks,
        onBackPreset: cubit.chooseBackPreset,
        onBackImage: cubit.chooseBackImage,
        onClearBack: cubit.clearBackImage,
        onClearCache: cubit.clearCache,
        onCalibrate: cubit.buildCalibrationSheet,
        // FT-087 : sur le web, le recto-verso s'active en bord court.
        duplexOn: isWeb ? Duplex.shortEdge : Duplex.longEdge,
      );
    }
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
          onHome: onHome,
          isWeb: isWeb,
          thumbnailImage: thumbnailImage,
          // FT-048 : la ligne Jetons ouvre l'écran Jetons (autonome, FT-049).
          onTokens: () => cubit.openPreview(tokens: true),
        );
      case ForgePhase.running:
        return MobileRunningScreen(
          state: state,
          onCancel: cubit.cancel,
          onSettings: cubit.openSettings,
        );
      case ForgePhase.preview:
        // FT-049 : l'écran Jetons a son propre écran ; retour → Repos.
        if (state.preview!.tokensOpen) {
          return MobileTokensScreen(
            state: state,
            thumbnailImage: thumbnailImage,
            onBack: cubit.closePreview,
            onToggle: cubit.toggleToken,
            onQty: cubit.setTokenQty,
            onCheckAll: cubit.setAllTokens,
            onForge: cubit.forge,
            onStyle: cubit.openCard,
            onPickBack: cubit.openBackPicker,
            onMode: cubit.setTokenDuplex,
            onCloseCard: cubit.closeCard,
            onSelect: cubit.selectVariant,
            onRetry: cubit.retryPrintings,
            onCloseBackPicker: cubit.closeBackPicker,
            onSetBack: cubit.setTokenBack,
          );
        }
        return MobilePreviewScreen(
          state: state,
          thumbnailImage: thumbnailImage,
          onBack: cubit.closePreview,
          onOpen: cubit.openCard,
          onForge: cubit.forge,
          onCloseCard: cubit.closeCard,
          onSelect: cubit.selectVariant,
          onRetry: cubit.retryPrintings,
          onApplyCount: cubit.setApplyCount,
          onRegroup: cubit.regroupOpen,
          onUndo: cubit.undoPreview,
          onDismissUndo: cubit.dismissUndo,
        );
      case ForgePhase.done:
        return MobileDoneScreen(
          state: state,
          pageRenderer: pageRenderer,
          onSettings: cubit.openSettings,
          onSharePdf: cubit.sharePdf,
          onDownloadPdf: cubit.downloadPdfs,
          onNewDecklist: cubit.newDecklist,
          isWeb: isWeb,
        );
    }
  }
}
