import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Pastille de touche (FT-084, maquette H) : mono 11, h 20, bordure `bd`
/// (2 px en bas), fond `sf2`.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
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
