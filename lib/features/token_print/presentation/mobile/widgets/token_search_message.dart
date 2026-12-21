import '../../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../token_print_keys.dart';

/// Message centré de la recherche (FT-071, maquette 3e / 3f) : pastille 56
/// carrée `sf2`, titre 16/700, texte 14 `fg3`, « Réessayer » éventuel (FT-091 :
/// à l'encre, seul « Imprimer » porte l'orange).
class TokenSearchMessage extends StatelessWidget {
  const TokenSearchMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final retry = onRetry;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c.sf2),
              child: Icon(icon, size: 28, color: c.fg3),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ForgeText.ui(16, color: c.fg1, weight: FontWeight.w700),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                body,
                textAlign: TextAlign.center,
                style: ForgeText.ui(14, color: c.fg3, height: 1.5),
              ),
            ),
            if (retry != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: MobileSecondaryButton(
                  key: TokenPrintKeys.searchRetry,
                  label: AppStrings.of(context).retryLabel,
                  icon: Icons.refresh,
                  onPressed: retry,
                  height: 44,
                  horizontalPadding: 16,
                  fontSize: 15,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
