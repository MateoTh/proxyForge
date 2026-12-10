import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_radius.dart';
import 'card_format_scope.dart';

/// Rectangle `sf2` balayé par un dégradé `shim` (1,6 s en boucle) ; FT-091 :
/// rayon 0 par défaut (`hl` est réservé au survol).
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.radius = ForgeRadius.none,
  });

  final double? width;
  final double? height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: ColoredBox(
          color: c.sf2,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => FractionalTranslation(
              translation: Offset(-1 + 2 * _controller.value, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, c.shim, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tuile en chargement : image + deux lignes. `grid` (ratio 63:88, lignes
/// 80 %×13 et 45 %×11) ou `printing` (h 190, lignes 60 %×12 et 80 %×12).
class SkeletonTile extends StatelessWidget {
  const SkeletonTile.grid({super.key})
    : _printing = false,
      width = null,
      height = null;

  /// [width] / [height] : 136 × 190 (desktop) ; la feuille mobile (FT-045)
  /// passe 124 × 173.
  const SkeletonTile.printing({
    super.key,
    double this.width = 136,
    double this.height = 190,
  }) : _printing = true;

  final bool _printing;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (_printing)
          SkeletonBox(width: width, height: height)
        else
          AspectRatio(
            aspectRatio: CardFormatScope.of(context).aspectRatio,
            child: const SkeletonBox(),
          ),
        FractionallySizedBox(
          widthFactor: _printing ? .6 : .8,
          child: SkeletonBox(height: _printing ? 12 : 13),
        ),
        FractionallySizedBox(
          widthFactor: _printing ? .8 : .45,
          child: SkeletonBox(height: _printing ? 12 : 11),
        ),
      ],
    );
    // Dans une bande horizontale, la largeur doit être explicite.
    return _printing ? SizedBox(width: width, child: column) : column;
  }
}
