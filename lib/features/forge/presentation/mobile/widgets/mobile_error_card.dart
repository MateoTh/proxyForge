import 'package:flutter/material.dart';

import '../../../domain/models/forge_failure.dart';
import '../../formats.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_icons.dart';
import '../../theme/forge_text.dart';
import '../mobile_formats.dart';
import '../mobile_keys.dart';
import 'mobile_buttons.dart';

/// Carte d'erreur bloquante mobile (maquette rangée 6) : `padding 16`, `gap
/// 14`, bordure `er`, fond `erbg`, radius 12 ; titre 15/600, corps 13.5 ;
/// « Réessayer » (si la cause le permet) et « Modifier la decklist » à
/// parts égales, 44 px.
class MobileErrorCard extends StatelessWidget {
  const MobileErrorCard({
    super.key,
    required this.failure,
    required this.onRetry,
    required this.onEdit,
  });

  final ForgeFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.erbg,
        border: Border.all(color: c.er),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(ForgeIcons.circleX, size: 20, color: c.er),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      failureTitle(failure),
                      style: ForgeText.ui(
                        15,
                        color: c.fg1,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      failureBody(failure),
                      style: ForgeText.ui(13.5, color: c.fg3, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              if (failure.retryable)
                Expanded(
                  child: MobilePrimaryButton(
                    key: MobileKeys.retryButton,
                    label: retryLabel,
                    height: 44,
                    radius: 10,
                    fontSize: 14,
                    weight: FontWeight.w500,
                    onPressed: onRetry,
                  ),
                ),
              Expanded(
                child: MobileSecondaryButton(
                  key: MobileKeys.editButton,
                  label: editDecklistLabel,
                  onPressed: onEdit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
