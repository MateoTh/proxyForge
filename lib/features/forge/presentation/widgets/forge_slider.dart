import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';

/// Curseur à pas de la charte (FT-100, maquette S3 et S4) : piste de 2
/// (`fg1` remplie, `bd` vide), poignée carrée de 16 en `paper` à filet 2
/// `fg1`, hauteur 20. Le libellé et la valeur vont au-dessus, dans la ligne
/// posée par l'appelant.
class ForgeSlider extends StatelessWidget {
  const ForgeSlider({
    super.key,
    required this.value,
    required this.max,
    required this.step,
    required this.onChanged,
  });

  static const double height = 20;

  final int value;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox(
      height: height,
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 2,
          activeTrackColor: c.fg1,
          inactiveTrackColor: c.bd,
          thumbColor: c.fg1,
          trackShape: const _EdgeTrack(),
          overlayShape: SliderComponentShape.noOverlay,
          thumbShape: _SquareThumb(fill: c.paper, border: c.fg1),
          tickMarkShape: SliderTickMarkShape.noTickMark,
          showValueIndicator: ShowValueIndicator.never,
        ),
        child: Slider(
          value: value.toDouble(),
          max: max.toDouble(),
          divisions: max ~/ step,
          onChanged: (v) => onChanged(v.round()),
        ),
      ),
    );
  }
}

/// Piste d'un bord à l'autre, moins une demi-poignée de chaque côté.
class _EdgeTrack extends RectangularSliderTrackShape {
  const _EdgeTrack();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    const half = _SquareThumb.side / 2;
    final h = sliderTheme.trackHeight ?? 2;
    final top = offset.dy + (parentBox.size.height - h) / 2;
    return Rect.fromLTWH(
      offset.dx + half,
      top,
      parentBox.size.width - 2 * half,
      h,
    );
  }
}

/// Poignée carrée de 16, rayon 0 (FT-091).
class _SquareThumb extends SliderComponentShape {
  const _SquareThumb({required this.fill, required this.border});

  static const double side = 16;

  final Color fill;
  final Color border;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(side);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final rect = Rect.fromCenter(center: center, width: side, height: side);
    context.canvas
      ..drawRect(rect, Paint()..color = fill)
      ..drawRect(
        rect.deflate(1),
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }
}
