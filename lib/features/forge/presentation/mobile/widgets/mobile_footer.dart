import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';

/// Pied collé en bas (maquette) : fond `sf`, bordure haute `hl`, `padding
/// 12 16` par défaut, puis la zone de l'indicateur home (`SafeArea`).
class MobileFooter extends StatelessWidget {
  const MobileFooter({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.hl)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
