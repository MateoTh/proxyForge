import 'package:flutter/material.dart';

import '../../domain/models/forge_settings.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// FT-092, FT-107 : échelle d'upscale ×2 / ×3 / ×4 (pied de la carte
/// decklist sur desktop).
/// Segmenté de la charte (K) : 32 de haut, filet `bd`, cases à marges 12 ;
/// la case choisie s'inverse à l'encre, sans coche.
class ScaleSegmented extends StatelessWidget {
  const ScaleSegmented({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Scale selected;
  final ValueChanged<Scale> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: 32,
      decoration: BoxDecoration(border: Border.all(color: c.bd)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final scale in Scale.values)
            InkWell(
              onTap: () => onChanged(scale),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scale == selected ? c.fg1 : null,
                  border: scale == Scale.values.first
                      ? null
                      : Border(left: BorderSide(color: c.bd)),
                ),
                child: Text(
                  scale.label,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: scale == selected ? c.bg : c.fg3,
                    weight: scale == selected
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
