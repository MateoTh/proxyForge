import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Pastille de touche (FT-084, maquette H) : mono 11, h 20, bordure `bd`
/// (2 px en bas), fond `sf2`. [onTooltip] : version claire sur fond `tip`.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key, this.onTooltip = false});

  final String label;
  final bool onTooltip;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    if (onTooltip) {
      return Container(
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0x477F7F7F),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: ForgeText.mono(11, color: c.tipFg, weight: FontWeight.w500),
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border(
          top: BorderSide(color: c.bd),
          left: BorderSide(color: c.bd),
          right: BorderSide(color: c.bd),
          bottom: BorderSide(color: c.bd, width: 2),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: ForgeText.mono(11, color: c.fg2, weight: FontWeight.w500),
      ),
    );
  }
}
