import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';

/// Logo proxyforge (FT-039), **peint** (pas d'asset, pas de dépendance SVG) :
/// un carré arrondi [card] contenant une grille 3×3 de cellules [cell] **sans
/// la cellule centrale**. Repère 64×64 de la maquette
/// (`refs/identity/proxyforge-mark.svg`), mis à l'échelle sur [size].
class ProxyforgeMark extends StatelessWidget {
  const ProxyforgeMark({super.key, this.size = 16, this.card, this.cell});

  final double size;

  /// Défaut : accent (`pr`).
  final Color? card;

  /// Défaut : surface (`sf`).
  final Color? cell;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MarkPainter(card: card ?? c.pr, cell: cell ?? c.sf),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.card, required this.cell});

  final Color card;
  final Color cell;

  // Cellules dans le repère 64×64 : grille 3×3 sans le centre (27.5, 26).
  static const _cells = <Offset>[
    Offset(14, 12.5),
    Offset(27.5, 12.5),
    Offset(41, 12.5),
    Offset(14, 26),
    Offset(41, 26),
    Offset(14, 39.5),
    Offset(27.5, 39.5),
    Offset(41, 39.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    RRect rr(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * s, y * s, w * s, h * s),
          Radius.circular(r * s),
        );
    canvas.drawRRect(rr(6, 5, 52, 54, 10), Paint()..color = card);
    final cellPaint = Paint()..color = cell;
    for (final o in _cells) {
      canvas.drawRRect(rr(o.dx, o.dy, 9, 12, 1), cellPaint);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.card != card || old.cell != cell;
}

/// Barre de titre / marque (FT-039) : 38 px, fond `sf`, bordure basse `hl`,
/// logo + wordmark « proxyforge » centrés. Sur macOS la barre de titre native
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
        border: Border(bottom: BorderSide(color: c.hl)),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ProxyforgeMark(size: 16),
          const SizedBox(width: 7),
          Text(
            'proxyforge',
            style: ForgeText.ui(13, color: c.fg3, weight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
