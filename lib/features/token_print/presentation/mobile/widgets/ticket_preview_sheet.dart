import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/mobile/widgets/mobile_token_row.dart'
    show TokenCounter;
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../cubit/token_print_cubit.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';
import 'ticket_paper.dart';

/// Aperçu d'un ticket (FT-071, maquette rangée 4) : poignée, nom + type +
/// croix, ticket réel 204 de large sur fond `bg`, code · artiste, quantité,
/// « Ajouter à la série » et « Imprimer maintenant ».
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
    final art = preview.art;
    final qty = preview.quantity;
    final artist = art.artist;
    return Container(
      key: TokenPrintKeys.previewSheet,
      decoration: BoxDecoration(
        color: c.sf,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E191E25),
            offset: Offset(0, -8),
            blurRadius: 24,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.bd,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 1,
                        children: [
                          Text(
                            art.name,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(
                              17,
                              color: c.fg1,
                              weight: FontWeight.w600,
                            ).copyWith(letterSpacing: -0.01 * 17),
                          ),
                          Text(
                            art.typeLine,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.ui(12.5, color: c.fg3),
                          ),
                        ],
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        key: TokenPrintKeys.previewClose,
                        padding: EdgeInsets.zero,
                        onPressed: onClose,
                        icon: Icon(ForgeIcons.x, size: 20, color: c.fg3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: TicketPaper(
                  key: TokenPrintKeys.previewTicket,
                  width: 204,
                  png: preview.png,
                  child: switch (preview.status) {
                    TicketPreviewStatus.ready => null,
                    TicketPreviewStatus.loading => Center(
                      child: SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: c.pr,
                        ),
                      ),
                    ),
                    TicketPreviewStatus.failed => _Failed(onRetry: onRetry),
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                spacing: 6,
                children: [
                  Text(
                    tokenCodeLabel(art.set, art.number),
                    style: ForgeText.mono(
                      12.5,
                      color: c.fg2,
                      weight: FontWeight.w500,
                    ),
                  ),
                  if (artist != null) ...[
                    Text('·', style: ForgeText.ui(13, color: c.fg4)),
                    Flexible(
                      child: Text(
                        artist,
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(13, color: c.fg3),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        quantityLabel,
                        style: ForgeText.ui(15, color: c.fg1),
                      ),
                    ),
                    TokenCounter(
                      value: qty,
                      minusKey: TokenPrintKeys.previewMinus,
                      plusKey: TokenPrintKeys.previewPlus,
                      onMinus: qty > 1 ? () => onQuantity(qty - 1) : null,
                      onPlus: qty < TokenPrintCubit.maxQuantity
                          ? () => onQuantity(qty + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  MobilePrimaryButton(
                    key: TokenPrintKeys.previewAdd,
                    label: addToSeriesLabel,
                    icon: Icons.add,
                    onPressed: preview.ready ? onAdd : null,
                  ),
                  MobileSecondaryButton(
                    key: TokenPrintKeys.previewPrintNow,
                    label: printNowLabel,
                    icon: ForgeIcons.printer,
                    radius: 12,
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
            artUnavailableLabel,
            textAlign: TextAlign.center,
            style: ForgeText.ui(13, color: c.fg3),
          ),
          MobileChipButton(
            key: TokenPrintKeys.previewRetry,
            label: retryLabel,
            icon: Icons.refresh,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
