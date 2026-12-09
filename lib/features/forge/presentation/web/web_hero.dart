import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';

/// FT-089 : fond `--hero` de la maquette, en trois couches : une couleur de
/// base et deux radiales **elliptiques** de `pr` (un `BoxDecoration` ne tient
/// qu'un dégradé). [fadeToBg] ajoute un fondu vers `bg` sur les 90 derniers
/// pixels (décor de l'accueil téléphone).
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xFF1F1D3A) : const Color(0xFFF1EEFE);
    final a1 = dark ? .42 : .26;
    final a2 = dark ? .22 : .14;
    Widget layer(Offset center, Size radii, double alpha, double stop) =>
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(center.dx * 2 - 1, center.dy * 2 - 1),
                radius: .5,
                colors: [
                  c.pr.withValues(alpha: alpha),
                  c.pr.withValues(alpha: 0),
                ],
                stops: [0, stop],
                transform: _Ellipse(center, radii),
              ),
            ),
          ),
        );
    final content = Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: base)),
        layer(const Offset(.85, .10), const Size(1.2, .9), a1, .6),
        layer(const Offset(0, 1), const Size(.8, .7), a2, .7),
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

/// Étire la radiale circulaire (rayon = la moitié du petit côté) en ellipse
/// de [radii] × la boîte, autour de [center] (fractions de la boîte), comme
/// `radial-gradient(120% 90% at 85% 10%, …)`.
class _Ellipse extends GradientTransform {
  const _Ellipse(this.center, this.radii);

  final Offset center;
  final Size radii;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final cx = bounds.left + bounds.width * center.dx;
    final cy = bounds.top + bounds.height * center.dy;
    final r = bounds.shortestSide / 2;
    if (r == 0) return Matrix4.identity();
    final sx = bounds.width * radii.width / r;
    final sy = bounds.height * radii.height / r;
    return Matrix4.identity()
      ..translateByDouble(cx, cy, 0, 1)
      ..scaleByDouble(sx, sy, 1, 1)
      ..translateByDouble(-cx, -cy, 0, 1);
  }
}
