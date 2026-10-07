import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../forge/presentation/theme/forge_colors.dart';
import '../../../forge/presentation/widgets/card_tile.dart' show ThumbnailImage;
import '../cubit/token_print_cubit.dart';
import '../cubit/token_print_state.dart';
import 'screens/mobile_strip_screen.dart';
import 'screens/mobile_token_print_screen.dart';
import 'token_print_keys.dart';
import 'widgets/ticket_preview_sheet.dart';

/// Page « Jetons thermiques » (FT-071) : écran série / résultats, ou la
/// bande ; la feuille d'aperçu se pose par-dessus, avec son voile.
class TokenPrintPage extends StatelessWidget {
  const TokenPrintPage({
    super.key,
    required this.thumbnailImage,
    required this.onHome,
  });

  final ThumbnailImage thumbnailImage;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return BlocBuilder<TokenPrintCubit, TokenPrintState>(
      builder: (context, state) {
        final cubit = context.read<TokenPrintCubit>();
        final preview = state.preview;
        return Scaffold(
          key: TokenPrintKeys.tokensScreen,
          backgroundColor: c.bg,
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: state.stripOpen
                    ? MobileStripScreen(
                        tickets: state.ticketCount,
                        png: state.stripPng,
                        onBack: cubit.closeStrip,
                      )
                    : MobileTokenPrintScreen(
                        state: state,
                        thumbnailImage: thumbnailImage,
                        onHome: onHome,
                        onSearch: cubit.search,
                        onClearSearch: cubit.clearSearch,
                        onRetrySearch: cubit.retrySearch,
                        onOpen: cubit.openPreview,
                        onSeriesQuantity: cubit.setSeriesQuantity,
                        onRemove: cubit.removeFromSeries,
                        onOpenStrip: cubit.openStrip,
                      ),
              ),
              if (preview != null) ...[
                Positioned.fill(
                  child: GestureDetector(
                    key: TokenPrintKeys.previewScrim,
                    behavior: HitTestBehavior.opaque,
                    onTap: cubit.closePreview,
                    child: ColoredBox(color: c.scrim),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: TicketPreviewSheet(
                    preview: preview,
                    onClose: cubit.closePreview,
                    onRetry: cubit.retryPreview,
                    onQuantity: cubit.setPreviewQuantity,
                    onAdd: cubit.addPreviewToSeries,
                    onPrintNow: null,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
