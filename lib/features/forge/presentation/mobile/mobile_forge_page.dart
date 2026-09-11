import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/forge_cubit.dart';
import '../cubit/forge_state.dart';
import '../theme/forge_colors.dart';
import '../widgets/card_tile.dart' show ThumbnailImage;
import 'screens/mobile_home_screen.dart';
import 'screens/mobile_preview_screen.dart';
import 'screens/mobile_running_screen.dart';
import 'widgets/mobile_top_bar.dart';

/// Page mobile (FT-044) : une pile d'écrans choisie par `ForgePhase`, le
/// même `ForgeCubit` que le desktop. Sur mobile, **Forger** depuis Repos
/// ouvre l'Aperçu ; c'est l'Aperçu (FT-045) qui lance la forge.
class MobileForgePage extends StatelessWidget {
  const MobileForgePage({super.key, this.thumbnailImage = _networkThumbnail});

  /// Vignettes de l'Aperçu (CDN Scryfall) ; injectable pour les tests.
  final ThumbnailImage thumbnailImage;

  static ImageProvider _networkThumbnail(Uri url) =>
      NetworkImage(url.toString());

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
    switch (state.phase) {
      case ForgePhase.idle:
      case ForgePhase.failed:
        return MobileHomeScreen(
          state: state,
          onText: cubit.pasteText,
          onForge: cubit.openPreview,
          onSettings: cubit.openSettings,
          onRetry: cubit.openPreview,
        );
      case ForgePhase.running:
        return MobileRunningScreen(
          state: state,
          onCancel: cubit.cancel,
          onSettings: cubit.openSettings,
        );
      case ForgePhase.preview:
        return MobilePreviewScreen(
          state: state,
          thumbnailImage: thumbnailImage,
          onBack: cubit.closePreview,
          onOpen: cubit.openCard,
          onForge: cubit.forge,
          onCloseCard: cubit.closeCard,
          onSelect: cubit.selectVariant,
          onRetry: cubit.retryPrintings,
        );
      case ForgePhase.done:
        // Placeholder technique : Terminé (FT-046).
        return Column(children: [MobileTopBar(onSettings: cubit.openSettings)]);
    }
  }
}
