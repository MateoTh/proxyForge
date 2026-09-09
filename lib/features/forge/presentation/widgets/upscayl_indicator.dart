import 'package:flutter/material.dart';

import '../../domain/models/upscayl_status.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// « Moteur d'upscale intégré » (ok, FT-031) / « Upscayl détecté — chemin »
/// (ok) / « Upscayl introuvable · Continuer sans upscale » (wa). Rien tant
/// que la détection n'a pas rendu.
class UpscaylIndicator extends StatelessWidget {
  const UpscaylIndicator({
    super.key,
    required this.status,
    required this.onContinueWithout,
  });

  final UpscaylStatus status;
  final VoidCallback onContinueWithout;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final label = ForgeText.ui(13, color: c.fg2);
    return switch (status) {
      UpscaylUnknown() => const SizedBox.shrink(),
      UpscaylDetected(bundled: true) => Row(
        spacing: 8,
        children: [
          Icon(ForgeIcons.checkCircle, size: 16, color: c.ok),
          Text(bundledEngineLabel, style: label),
        ],
      ),
      UpscaylDetected(:final path) => Row(
        spacing: 8,
        children: [
          Icon(ForgeIcons.checkCircle, size: 16, color: c.ok),
          Text('Upscayl détecté', style: label),
          Text('—', style: ForgeText.ui(13, color: c.fg4)),
          Flexible(
            child: Text(
              path,
              overflow: TextOverflow.ellipsis,
              style: ForgeText.mono(12, color: c.fg3),
            ),
          ),
        ],
      ),
      UpscaylMissing() => Row(
        spacing: 8,
        children: [
          Icon(ForgeIcons.alert, size: 16, color: c.wa),
          Text('Upscayl introuvable', style: label),
          Text('·', style: ForgeText.ui(13, color: c.fg4)),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onContinueWithout,
              child: Text(
                'Continuer sans upscale',
                style: ForgeText.ui(13, color: c.prt).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: c.prt,
                ),
              ),
            ),
          ),
        ],
      ),
    };
  }
}
