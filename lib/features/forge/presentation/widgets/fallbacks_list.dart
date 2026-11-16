import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// « Restées en anglais » (FT-079, maquette B2) : les cartes retombées en
/// anglais et leur raison ; un clic ouvre la carte.
class FallbacksList extends StatelessWidget {
  const FallbacksList({super.key, required this.preview, required this.onOpen});

  final PreviewState preview;
  final void Function(CardKey key) onOpen;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final cards = preview.cards.where((x) => x.fallback).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.hl),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            fallbacksTitle,
            style: ForgeText.ui(14, color: c.fg1, weight: FontWeight.w600),
          ),
          for (final card in cards)
            InkWell(
              key: ForgeKeys.fallbackRow(card.key),
              onTap: () => onOpen(card.key),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  spacing: 10,
                  children: [
                    Icon(ForgeIcons.alert, size: 14, color: c.wa),
                    Text(
                      card.name,
                      style: ForgeText.ui(
                        13,
                        color: c.fg1,
                        weight: FontWeight.w500,
                      ),
                    ),
                    Text(card.code, style: ForgeText.mono(12, color: c.fg3)),
                    Expanded(
                      child: Text(
                        // FT-080 : « · MID 122 existe en français. »
                        fallbackReasonWith(
                          preview.alternativeFor(card),
                          card.explicitLang ?? preview.preferredLanguage,
                        ),
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.ui(13, color: c.fg3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Text(
            fallbacksHint(preview.preferredLanguage),
            style: ForgeText.ui(12, color: c.fg4),
          ),
        ],
      ),
    );
  }
}
