import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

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

  /// Défaut : accent (`pr`), le seul orange du logo.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MarkPainter(ink: ink ?? c.fg1, accent: accent ?? c.pr),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.ink, required this.accent});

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
  bool shouldRepaint(_MarkPainter old) =>
      old.ink != ink || old.accent != accent;
}

/// Barre de titre / marque (FT-039) : 38 px, fond `sf`, filet bas `bd`,
/// logo + logotype « proxyforge » centrés (FT-091 : Archivo 700 `fg1`,
/// interlettrage −1 %, marque de 1,25 × le corps, à 0,4 × la marque du
/// texte). Sur macOS la barre de titre native
/// est transparente (`MainFlutterWindow`) : les pastilles se posent à gauche,
/// la bande du haut reste draggable.
class BrandBar extends StatelessWidget {
  const BrandBar({super.key});

  static const double height = 38;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ProxyforgeMark(size: 16),
          const SizedBox(width: 6),
          Text(
            'proxyforge',
            style: ForgeText.ui(
              13,
              color: c.fg1,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: -0.13),
          ),
        ],
      ),
    );
  }
}
