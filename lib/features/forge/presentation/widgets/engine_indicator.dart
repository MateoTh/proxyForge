import 'package:flutter/material.dart';

import '../../domain/models/engine_status.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';

/// « Moteur d'upscale intégré » (ok, FT-032) / « Moteur d'upscale
/// indisponible · Continuer sans upscale » (wa). Rien tant que la détection
/// n'a pas rendu.
class EngineIndicator extends StatelessWidget {
  const EngineIndicator({
    super.key,
    required this.status,
    required this.onContinueWithout,
  });

  final EngineStatus status;
  final VoidCallback onContinueWithout;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final label = ForgeText.ui(13, color: c.fg2);
    return switch (status) {
      EngineDetecting() => const SizedBox.shrink(),
      EngineReady() => Row(
        spacing: 8,
        children: [
          Icon(ForgeIcons.checkCircle, size: 16, color: c.ok),
          Text(bundledEngineLabel, style: label),
        ],
      ),
      EngineUnavailable() => Row(
        spacing: 8,
        children: [
          Icon(ForgeIcons.alert, size: 16, color: c.wa),
          Text(engineUnavailableLabel, style: label),
          Text('·', style: ForgeText.ui(13, color: c.fg4)),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onContinueWithout,
              child: Text(
                'Continuer sans upscale',
                style: ForgeText.ui(13, color: c.fg1).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: c.fg1,
                ),
              ),
            ),
          ),
        ],
      ),
    };
  }
}
