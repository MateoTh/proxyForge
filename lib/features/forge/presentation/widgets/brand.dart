import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';

/// Logo proxyforge (FT-091, `refs/theme-forge/logo/geometrie-logo.txt`),
/// **peint** : grille 3 × 3 de carrés pleins, sans arrondi ni tuile de fond,
/// huit à l'encre [ink], celui du centre en [accent]. Repère 64 : carrés de
/// 16 aux positions 4, 24 et 44. En 16, 24, 32 et 48 px, les carrés sont
/// calés au pixel (tableau « petites tailles ») ; ailleurs, le repère est mis
/// à l'échelle.
class ProxyforgeMark extends StatelessWidget {
  const ProxyforgeMark({super.key, this.size = 16, this.ink, this.accent});

  final double size;

  /// Défaut : encre (`fg1`).
  final Color? ink;

  /// Défaut : l'orange du logo ([ForgeColors.brand]), quel que soit l'accent
  /// du jeu (FT-114).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: ProxyforgeMarkPainter(
          ink: ink ?? c.fg1,
          accent: accent ?? ForgeColors.brand,
        ),
      ),
    );
  }
}

class ProxyforgeMarkPainter extends CustomPainter {
  ProxyforgeMarkPainter({required this.ink, required this.accent});

  final Color ink;
  final Color accent;

  /// Petites tailles, en pixels entiers : côté et positions des carrés.
  static (double, List<double>)? _snapped(double size) => switch (size) {
    16 => (4, [1, 6, 11]),
    24 => (6, [2, 9, 16]),
    32 => (8, [2, 12, 22]),
    48 => (12, [3, 18, 33]),
    _ => null,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    final (side, at) =
        _snapped(size.width) ?? (16 * s, [4 * s, 24 * s, 44 * s]);
    final inkPaint = Paint()..color = ink;
    final accentPaint = Paint()..color = accent;
    for (final (row, y) in at.indexed) {
      for (final (col, x) in at.indexed) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, side, side),
          row == 1 && col == 1 ? accentPaint : inkPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(ProxyforgeMarkPainter old) =>
      old.ink != ink || old.accent != accent;
}
