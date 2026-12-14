import 'package:flutter/widgets.dart';

/// FT-124 : taille des vignettes de la bande du panneau — 136 × 190, ou
/// 100 × 140 sous 720 px de haut (maquette, petites fenêtres).
class BandTileSize extends InheritedWidget {
  const BandTileSize({super.key, required this.size, required super.child});

  static const Size regular = Size(136, 190);
  static const Size compact = Size(100, 140);

  final Size size;

  static Size of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BandTileSize>()?.size ??
      regular;

  @override
  bool updateShouldNotify(BandTileSize oldWidget) => size != oldWidget.size;
}
