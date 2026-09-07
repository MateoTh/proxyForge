import 'package:flutter/material.dart';

import '../../domain/models/forge_failure.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// Carte d'erreur bloquante : titre / corps par cause, « Réessayer » si la
/// cause le permet, « Modifier la decklist ».
class ErrorCard extends StatelessWidget {
  const ErrorCard({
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.erbg,
        border: Border.all(color: c.er),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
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
                    14,
                    color: c.fg1,
                    weight: FontWeight.w600,
                  ),
                ),
                Text(
                  failureBody(failure),
                  style: ForgeText.ui(13, color: c.fg3, height: 1.5),
                ),
              ],
            ),
          ),
          Row(
            spacing: 8,
            children: [
              if (failure.retryable)
                ForgePrimaryButton(
                  label: 'Réessayer',
                  height: 32,
                  horizontalPadding: 14,
                  onPressed: onRetry,
                ),
              ForgeSecondaryButton(
                label: 'Modifier la decklist',
                onPressed: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
