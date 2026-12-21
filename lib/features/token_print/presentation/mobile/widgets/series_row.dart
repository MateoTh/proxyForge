import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_token_row.dart'
    show TokenCounter;
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_icons.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../../cubit/token_print_cubit.dart';
import '../../cubit/token_print_state.dart';
import '../token_print_keys.dart';
import 'ticket_paper.dart';

/// Ligne de série (FT-104, TH1) : 72 au moins, filet bas `bd` ; ticket 40
/// de large, nom `body` gras, compteur 36, corbeille 44 `fg3` (FT-071,
/// gardée) ; balayage vers la gauche : « Supprimer » sur fond `er`.
class SeriesRow extends StatelessWidget {
  const SeriesRow({
    super.key,
    required this.index,
    required this.item,
    required this.onQuantity,
    required this.onRemove,
  });

  final int index;
  final SeriesItem item;
  final ValueChanged<int> onQuantity;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final qty = item.quantity;
    return Dismissible(
      key: ValueKey(item.art.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: ColoredBox(
        key: TokenPrintKeys.seriesSwipe(index),
        color: c.er,
        child: Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: 88,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 3,
              children: [
                Icon(ForgeIcons.trash, size: 18, color: c.onError),
                Text(
                  AppStrings.of(context).removeLabel,
                  style: ForgeText.ui(
                    ForgeSize.caption,
                    color: c.onError,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      child: Container(
        key: TokenPrintKeys.seriesRow(index),
        constraints: const BoxConstraints(minHeight: 72),
        decoration: BoxDecoration(
          color: c.bg,
          border: Border(bottom: BorderSide(color: c.bd)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            TicketPaper(
              key: TokenPrintKeys.seriesTicket(index),
              width: 40,
              png: item.png,
              subtle: true,
            ),
            Expanded(
              child: Text(
                item.art.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            TokenCounter(
              value: qty,
              minusKey: TokenPrintKeys.seriesMinus(index),
              plusKey: TokenPrintKeys.seriesPlus(index),
              onMinus: qty > 1 ? () => onQuantity(qty - 1) : null,
              onPlus: qty < TokenPrintCubit.maxQuantity
                  ? () => onQuantity(qty + 1)
                  : null,
            ),
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: TokenPrintKeys.seriesRemove(index),
                padding: EdgeInsets.zero,
                onPressed: onRemove,
                icon: Icon(ForgeIcons.trash, size: 18, color: c.fg3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
