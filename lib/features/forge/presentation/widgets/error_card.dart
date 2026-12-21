import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';

import '../../domain/models/forge_failure.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';
import 'game_scope.dart';

/// Carte d'erreur bloquante : titre / corps par cause, « Réessayer » si la
/// cause le permet, « Modifier la decklist ».
class ErrorCard extends StatelessWidget {
  const ErrorCard({
    super.key,
    required this.failure,
    required this.onRetry,
    required this.onEdit,
    this.stacked = false,
  });

  /// FT-092 : dans la colonne de Repos (452), les boutons passent sous le
  /// texte au lieu de lui prendre sa largeur.
  final bool stacked;

  final ForgeFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final message = Row(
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
                AppStrings.of(context).failureTitle(failure),
                style: ForgeText.ui(14, color: c.fg1, weight: FontWeight.w700),
              ),
              Text(
                AppStrings.of(context)
                    .failureBody(failure, copy: GameScope.copyOf(context)),
                style: ForgeText.ui(13, color: c.fg3, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (failure.retryable)
          ForgePrimaryButton(
            label: AppStrings.of(context).retryLabel,
            height: 32,
            horizontalPadding: 14,
            onPressed: onRetry,
          ),
        ForgeSecondaryButton(
          label: AppStrings.of(context).doneEditDecklistLabel,
          onPressed: onEdit,
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.erbg,
        border: Border.all(color: c.er),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                message,
                Padding(
                  padding: const EdgeInsets.only(left: 34),
                  child: actions,
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                Expanded(child: message),
                actions,
              ],
            ),
    );
  }
}
