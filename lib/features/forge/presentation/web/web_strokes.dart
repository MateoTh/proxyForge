import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';

/// Signature d'accueil du web (FT-105, charte page 1) : quelques barres
/// orange en diagonale à 24°, en fond, rognées à leur zone. `pr` en sombre,
/// `prt` en clair. Hors sémantique et hors pointeur.
class WebStrokes extends StatelessWidget {
  const WebStrokes({
    super.key,
    required this.bars,
    this.length = 1500,
    this.zoneKey = ForgeKeys.webStrokes,
    this.reference,
  });

  /// FT-111 : largeur de zone de la maquette (620 pour [wide]) ; au-delà,
  /// les barres grandissent en proportion, jamais en dessous. `null` :
  /// tailles fixes.
  final double? reference;

  /// Zone de la maquette à 1280 : de x = 660 au bord droit.
  static const double wideReference = 620;

  /// Clé de la zone rognée, sous `IgnorePointer` et `ExcludeSemantics`.
  final Key zoneKey;

  /// Ordinateur (W1 à W6) : zone à partir de x = 660.
  static const List<(double, double)> wide = [
    (170, 2),
    (270, 10),
    (314, 2),
    (490, 22),
    (545, 2),
    (690, 5),
  ];

  /// Téléphone (W8) : zone à partir de y = 160.
  static const List<(double, double)> phone = [
    (40, 2),
    (110, 8),
    (230, 16),
    (275, 2),
    (330, 4),
  ];

  static const double _angle = 24 * math.pi / 180;

  /// (x, largeur) de chaque barre dans la zone.
  final List<(double, double)> bars;
  final double length;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final color = Theme.of(context).brightness == Brightness.dark
        ? c.pr
        : c.prt;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          key: zoneKey,
          child: LayoutBuilder(
            builder: (context, box) {
              final ref = reference;
              final s = ref == null || !box.maxWidth.isFinite
                  ? 1.0
                  : math.max(1.0, box.maxWidth / ref);
              // FT-111 : assez longues pour couvrir la zone à 24°.
              final cover = box.maxHeight.isFinite
                  ? (box.maxHeight + 300) / math.cos(_angle) + 300
                  : 0.0;
              final height = math.max(length, cover);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (x, width) in bars)
                    Positioned(
                      left: x * s,
                      top: -300,
                      width: width * s,
                      height: height,
                      child: Transform.rotate(
                        angle: _angle,
                        child: ColoredBox(color: color),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
