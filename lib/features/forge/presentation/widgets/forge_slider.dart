import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Curseur à pas de la maquette Rendu (FT-060, artboard E) : libellé 13
/// `fg3` à gauche, piste `pr` / `hl` et pouce blanc cerclé `pr`, valeur mono
/// 13 `fg1` à droite.
class ForgeSlider extends StatelessWidget {
  const ForgeSlider({
    super.key,
    this.label,
    required this.value,
    required this.max,
    required this.step,
    required this.display,
    required this.onChanged,
  });

  /// `null` : pas de colonne de libellé (FT-063, le titre du groupe suffit).
  final String? label;
  final int value;
  final int max;
  final int step;

  /// Valeur affichée à droite (`+20`, `+15 %`).
  final String display;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 12,
      children: [
        if (label case final label?)
          SizedBox(
            width: 92,
            child: Text(label, style: ForgeText.ui(13, color: c.fg3)),
          ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: c.fg1,
              inactiveTrackColor: c.bd,
              thumbColor: c.fg1,
              trackShape: const RectangularSliderTrackShape(),
              overlayShape: SliderComponentShape.noOverlay,
              thumbShape: const _SquareThumb(),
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
        ),
        SizedBox(
          width: 56,
          child: Text(
            display,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.right,
            style: ForgeText.mono(13, color: c.fg1),
          ),
        ),
      ],
    );
  }
}

/// Pouce carré de 14 px en `thumbColor` (`fg1`) : un contrôle, rayon 0
/// (FT-091).
class _SquareThumb extends SliderComponentShape {
  const _SquareThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(14);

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
    context.canvas.drawRect(
      Rect.fromCenter(center: center, width: 14, height: 14),
      Paint()..color = sliderTheme.thumbColor!,
    );
  }
}
