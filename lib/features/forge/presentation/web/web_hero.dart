import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';

/// FT-089 : fond `--hero` de la maquette. FT-091 : l'orange est réservé et
/// Forge n'a ni teinte ni halo ; le fond est un aplat `sf2`. [fadeToBg]
/// ajoute un fondu vers `bg` sur les 90 derniers pixels (décor de l'accueil
/// téléphone).
class WebHeroBackground extends StatelessWidget {
  const WebHeroBackground({
    super.key,
    this.child,
    this.radius,
    this.fadeToBg = false,
  });

  final Widget? child;
  final BorderRadius? radius;
  final bool fadeToBg;

  static const double fadeHeight = 90;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final content = Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: c.sf2)),
        if (fadeToBg)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: fadeHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.bg.withValues(alpha: 0), c.bg],
                ),
              ),
            ),
          ),
        ?child,
      ],
    );
    final radius = this.radius;
    return radius == null
        ? content
        : ClipRRect(borderRadius: radius, child: content);
  }
}
