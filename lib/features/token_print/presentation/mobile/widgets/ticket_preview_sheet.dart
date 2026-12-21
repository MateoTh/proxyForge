import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_import_sheet.dart'
    show MobileSheetHeader;

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_token_row.dart'
    show TokenCounter;
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../cubit/token_print_cubit.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_keys.dart';
import 'ticket_paper.dart';

/// Aperçu d'un ticket (FT-104, TH2) : feuille au filet haut `fg1`, en-tête
/// 52 au nom, ticket réel de 220 centré, légende, quantité (compteur 44),
/// « Ajouter à la série » puis « Imprimer maintenant » (FT-071, gardé).
class TicketPreviewSheet extends StatelessWidget {
  const TicketPreviewSheet({
    super.key,
    required this.preview,
    required this.onClose,
    required this.onRetry,
    required this.onQuantity,
    required this.onAdd,
    required this.onPrintNow,
  });

  final TicketPreview preview;
  final VoidCallback onClose;
  final VoidCallback onRetry;
  final ValueChanged<int> onQuantity;
  final VoidCallback onAdd;

  /// `null` : inerte (FT-072).
  final VoidCallback? onPrintNow;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final qty = preview.quantity;
    return Container(
      key: TokenPrintKeys.previewSheet,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.fg1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MobileSheetHeader(
              title: preview.art.name,
              onClose: onClose,
              closeKey: TokenPrintKeys.previewClose,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  Center(
                    // FT-091 : le ticket garde son papier blanc réel, en
                    // couleur littérale dans `TicketPaper` (liste B).
                    child: TicketPaper(
                      key: TokenPrintKeys.previewTicket,
                      width: 220,
                      png: preview.png,
                      child: switch (preview.status) {
                        TicketPreviewStatus.ready => null,
                        TicketPreviewStatus.loading => const Center(
                          child: SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        ),
                        TicketPreviewStatus.failed => _Failed(onRetry: onRetry),
                      },
                    ),
                  ),
                  Text(
                    AppStrings.of(context).ticketPreviewNote,
                    textAlign: TextAlign.center,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.of(context).quantityLabel,
                          style: ForgeText.ui(
                            ForgeSize.body,
                            color: c.fg1,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TokenCounter(
                        value: qty,
                        size: 44,
                        minusKey: TokenPrintKeys.previewMinus,
                        plusKey: TokenPrintKeys.previewPlus,
                        onMinus: qty > 1 ? () => onQuantity(qty - 1) : null,
                        onPlus: qty < TokenPrintCubit.maxQuantity
                            ? () => onQuantity(qty + 1)
                            : null,
                      ),
                    ],
                  ),
                  MobilePrimaryButton(
                    key: TokenPrintKeys.previewAdd,
                    label: AppStrings.of(context).addToSeriesLabel,
                    onPressed: preview.ready ? onAdd : null,
                  ),
                  MobileSecondaryButton(
                    key: TokenPrintKeys.previewPrintNow,
                    label: AppStrings.of(context).printNowLabel,
                    icon: ForgeIcons.printer,
                    height: 48,
                    onPressed: preview.ready ? onPrintNow : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Text(
            AppStrings.of(context).artUnavailableLabel,
            textAlign: TextAlign.center,
            style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
          ),
          MobileChipButton(
            key: TokenPrintKeys.previewRetry,
            label: AppStrings.of(context).retryLabel,
            icon: Icons.refresh,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
