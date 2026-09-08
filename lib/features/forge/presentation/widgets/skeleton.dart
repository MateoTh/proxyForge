import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';

/// Rectangle `hl` balayé par un dégradé `shim` (1,6 s en boucle).
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = 8});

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
          color: c.hl,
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
  const SkeletonTile.grid({super.key}) : _printing = false;

  const SkeletonTile.printing({super.key}) : _printing = true;

  final bool _printing;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (_printing)
          const SkeletonBox(width: 136, height: 190)
        else
          const AspectRatio(aspectRatio: 63 / 88, child: SkeletonBox()),
        FractionallySizedBox(
          widthFactor: _printing ? .6 : .8,
          child: SkeletonBox(height: _printing ? 12 : 13, radius: 4),
        ),
        FractionallySizedBox(
          widthFactor: _printing ? .8 : .45,
          child: SkeletonBox(height: _printing ? 12 : 11, radius: 4),
        ),
      ],
    );
    // Dans une bande horizontale, la largeur doit être explicite.
    return _printing ? SizedBox(width: 136, child: column) : column;
  }
}
