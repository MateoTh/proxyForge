import 'package:flutter/material.dart';

import '../../../../forge/presentation/mobile/widgets/mobile_buttons.dart';
import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Message centré de la recherche (FT-071, maquette 3e / 3f) : pastille 56
/// `hl`, titre 16/600, texte 14 `fg3`, « Réessayer » éventuel.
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
              decoration: BoxDecoration(color: c.hl, shape: BoxShape.circle),
              child: Icon(icon, size: 28, color: c.fg3),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ForgeText.ui(16, color: c.fg1, weight: FontWeight.w600),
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
                child: MobilePrimaryButton(
                  key: TokenPrintKeys.searchRetry,
                  label: retryLabel,
                  icon: Icons.refresh,
                  onPressed: retry,
                  height: 44,
                  fontSize: 15,
                  weight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
