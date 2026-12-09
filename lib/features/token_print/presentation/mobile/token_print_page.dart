import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../forge/presentation/theme/forge_colors.dart';
import '../../../forge/presentation/widgets/card_tile.dart' show ThumbnailImage;
import '../cubit/token_print_cubit.dart';
import '../cubit/token_print_state.dart';
import 'screens/mobile_print_screen.dart';
import 'screens/mobile_print_settings_screen.dart';
import 'screens/mobile_strip_screen.dart';
import 'screens/mobile_token_print_screen.dart';
import 'token_print_keys.dart';
import 'widgets/printer_picker_sheet.dart';
import 'widgets/ticket_preview_sheet.dart';

/// Page « Jetons thermiques » : impression (FT-072), réglages d'impression
/// (FT-072), bande ou écran série / résultats (FT-071) ; les feuilles
/// d'aperçu et d'imprimante se posent par-dessus, avec leur voile.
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
        final picker = state.picker;
        final run = state.print;
        final connected = state.linkStatus == PrinterLinkStatus.connected;
        return Scaffold(
          key: TokenPrintKeys.tokensScreen,
          backgroundColor: c.bg,
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: run != null
                    ? MobilePrintScreen(
                        run: run,
                        onCancel: cubit.cancelPrint,
                        onRetry: cubit.retryPrint,
                        onBack: cubit.closePrint,
                        onPrintAgain: cubit.printAgain,
                        onNewSeries: cubit.newSeries,
                      )
                    : state.printSettingsOpen
                    ? MobilePrintSettingsScreen(
                        prefs: state.prefs,
                        connected: connected,
                        onBack: cubit.closePrintSettings,
                        onDensity: cubit.setDensity,
                        onForget: cubit.forgetPrinter,
                        onChoose: cubit.openPrinterPicker,
                      )
                    : state.stripOpen
                    ? MobileStripScreen(
                        tickets: state.ticketCount,
                        png: state.stripPng,
                        onBack: cubit.closeStrip,
                        onPrint: cubit.printSeries,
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
                        onPrintSeries: cubit.printSeries,
                        onChoosePrinter: cubit.openPrinterPicker,
                        onSettings: cubit.openPrintSettings,
                        connectedName: connected ? state.linkedName : null,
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
                    onPrintNow: cubit.printNow,
                  ),
                ),
              ],
              if (picker != null) ...[
                Positioned.fill(
                  child: GestureDetector(
                    key: TokenPrintKeys.pickerScrim,
                    behavior: HitTestBehavior.opaque,
                    onTap: cubit.closePrinterPicker,
                    child: ColoredBox(color: c.scrim),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: PrinterPickerSheet(
                    picker: picker,
                    onClose: cubit.closePrinterPicker,
                    onChoose: cubit.chooseDevice,
                    onToggleOthers: cubit.toggleOtherDevices,
                    onRescan: cubit.rescan,
                    onOpenSettings: cubit.openBluetoothSettings,
                    connectedId: connected ? state.prefs.printer?.id : null,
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
