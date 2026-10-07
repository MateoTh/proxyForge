import 'package:flutter/material.dart';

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

/// Ligne de série (FT-071, maquette rangées 5 et 10) : ticket 40 de large,
/// nom 15/500 + « ×n », code mono, compteur 36, corbeille 40 × 44 ;
/// balayage vers la gauche : « Supprimer » sur fond `er`.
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
                const Icon(ForgeIcons.trash, size: 18, color: Colors.white),
                Text(
                  removeLabel,
                  style: ForgeText.ui(
                    12.5,
                    color: Colors.white,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      child: Container(
        key: TokenPrintKeys.seriesRow(index),
        color: c.sf,
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.fromLTRB(12, 10, 2, 10),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(
                          item.art.name,
                          overflow: TextOverflow.ellipsis,
                          style: ForgeText.ui(
                            15,
                            color: c.fg1,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text('×$qty', style: ForgeText.mono(13, color: c.fg3)),
                    ],
                  ),
                  Text(
                    tokenCodeLabel(item.art.set, item.art.number),
                    style: ForgeText.mono(12, color: c.fg3),
                  ),
                ],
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
            SizedBox(
              width: 40,
              height: 44,
              child: IconButton(
                key: TokenPrintKeys.seriesRemove(index),
                padding: EdgeInsets.zero,
                onPressed: onRemove,
                icon: Icon(ForgeIcons.trash, size: 18, color: c.fg4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
