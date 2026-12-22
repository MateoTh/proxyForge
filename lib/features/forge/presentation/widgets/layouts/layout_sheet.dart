import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../l10n/app_strings.dart';
import '../../../domain/game/card_format.dart';
import '../../../domain/models/custom_layout.dart';
import '../../../domain/models/print_plan.dart';
import '../../../domain/models/print_settings.dart';
import '../../../domain/print_planner.dart';
import '../../../domain/silhouette_layout.dart';
import '../../theme/forge_colors.dart';
import '../../theme/forge_shadow.dart';
import '../../theme/forge_text.dart';
import 'layout_keys.dart';

/// FT-091 : tons de la feuille de l'éditeur (maquette ED3), un support
/// physique comme la planche : fond perdu plus clair que la carte.
const Color _bleedTone = Color(0xFFE3D9C4);
const Color _cardTone = Color(0xFFCDC1A9);

/// FT-137 (ED3, ED4, ED5, ED7) : la feuille à l'échelle — zone imprimable en
/// pointillés, et pour chaque emplacement son fond perdu (plus clair, coupé
/// au milieu des écarts étroits) et son trait de coupe (cadre, numéro au
/// centre). Un clic laisse vide / remplit. Copie de Silhouette : les repères
/// fixes et la zone de pose en pointillés orange.
class LayoutSheet extends StatelessWidget {
  const LayoutSheet({
    super.key,
    required this.layout,
    required this.bleed,
    required this.size,
    required this.onToggle,
    this.format = CardFormat.magic,
    this.error = false,
  });

  final CustomLayout layout;
  final Bleed bleed;
  final CardFormat format;

  /// Taille de la feuille à l'écran.
  final Size size;
  final ValueChanged<SlotPos> onToggle;

  /// Dépassement bloquant : les cartes fautives passent en rouge.
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final g = PrintPlanner.customGrid(layout, bleed, format: format);
    final k = size.width / g.pageWidth;
    Rect px(RectMm r) =>
        Rect.fromLTWH(r.x * k, r.y * k, r.width * k, r.height * k);
    final silhouette = layout.kind == CutLayout.silhouette;
    final zone = silhouette
        ? SilhouetteLayout.inset
        : PrintPlanner.printableMargin;
    final fills = silhouette
        ? SilhouetteLayout.registrationFills(
            layout.paper,
            width: g.pageWidth,
            height: g.pageHeight,
          )
        : const <RectMm>[];

    bool faulty(RectMm tile) {
      if (!error) return false;
      final limit = silhouette ? SilhouetteLayout.inset : 0.0;
      const e = 1e-6;
      if (tile.x < limit - e ||
          tile.y < limit - e ||
          tile.right > g.pageWidth - limit + e ||
          tile.bottom > g.pageHeight - limit + e) {
        return true;
      }
      return fills.any(
        (m) =>
            math.min(tile.right, m.right) - math.max(tile.x, m.x) > e &&
            math.min(tile.bottom, m.bottom) - math.max(tile.y, m.y) > e,
      );
    }

    final children = <Widget>[
      Positioned.fill(
        child: CustomPaint(
          painter: _ZonePainter(
            inset: zone * k,
            color: silhouette ? c.pr : c.ink.withValues(alpha: .45),
          ),
        ),
      ),
      if (silhouette)
        Positioned.fromRect(
          key: LayoutKeys.silhouetteZone,
          rect: Rect.fromLTRB(
            zone * k,
            zone * k,
            size.width - zone * k,
            size.height - zone * k,
          ),
          child: const SizedBox.expand(),
        ),
      for (final m in fills)
        Positioned.fromRect(
          rect: px(m),
          child: ColoredBox(color: c.ink),
        ),
    ];
    for (final (column, row) in [
      for (var r = 0; r < layout.rows; r++)
        for (var col = 0; col < layout.columns; col++) (col, r),
    ]) {
      final tile = g.tile(column, row);
      final visible = g.clip(column, row) ?? tile;
      final blank = layout.isBlank((column, row));
      final bad = faulty(tile);
      if (!blank) {
        children.add(
          Positioned.fromRect(
            rect: px(visible),
            child: IgnorePointer(
              child: ColoredBox(
                color: bad ? Color.lerp(_bleedTone, c.er, .25)! : _bleedTone,
              ),
            ),
          ),
        );
      }
      final number = layout.slotNumber((column, row));
      children.add(
        Positioned.fromRect(
          rect: px(g.card(column, row)),
          child: LayoutSlotView(
            key: LayoutKeys.slot(number),
            number: number,
            blank: blank,
            faulty: bad,
            onTap: () => onToggle((column, row)),
          ),
        ),
      );
    }
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: c.paper,
        boxShadow: ForgeShadow.ofColors(c),
      ),
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }
}

/// Un emplacement : carte (cadre, numéro) ou vide (hachuré, numéro et
/// « vide ») ; rouge s'il dépasse (ED5).
class LayoutSlotView extends StatelessWidget {
  const LayoutSlotView({
    super.key,
    required this.number,
    required this.blank,
    required this.faulty,
    required this.onTap,
  });

  final int number;
  final bool blank;
  final bool faulty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = AppStrings.of(context);
    final ink = c.ink;
    final Widget body;
    if (blank) {
      body = CustomPaint(
        painter: HatchPainter(color: ink.withValues(alpha: .22)),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: ink.withValues(alpha: .35)),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$number',
                  style: ForgeText.mono(
                    ForgeSize.caption,
                    color: ink.withValues(alpha: .6),
                  ),
                ),
                Text(
                  s.emptySlot,
                  style: ForgeText.ui(
                    ForgeSize.caption,
                    color: ink,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      body = Container(
        decoration: BoxDecoration(
          color: faulty ? Color.lerp(_cardTone, c.er, .35) : _cardTone,
          border: Border.all(color: faulty ? c.er : ink),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$number',
            style: ForgeText.mono(ForgeSize.body, color: ink),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      toggled: blank,
      label: s.slotLabel(number),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: body,
        ),
      ),
    );
  }
}

/// Hachures à 45°, partagées par l'éditeur et la planche (ED4, ED8).
class HatchPainter extends CustomPainter {
  const HatchPainter({required this.color, this.step = 9});

  final Color color;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    paintHatch(canvas, Offset.zero & size, color, step: step);
  }

  @override
  bool shouldRepaint(HatchPainter old) =>
      old.color != color || old.step != step;
}

/// Hachures à 45° dans [rect].
void paintHatch(Canvas canvas, Rect rect, Color color, {double step = 9}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = 1;
  canvas.save();
  canvas.clipRect(rect);
  for (var d = -rect.height; d < rect.width; d += step) {
    canvas.drawLine(
      Offset(rect.left + d, rect.bottom),
      Offset(rect.left + d + rect.height, rect.top),
      paint,
    );
  }
  canvas.restore();
}

/// Contour en tirets de la zone imprimable (ou de la zone des repères), à
/// [inset] des bords.
class _ZonePainter extends CustomPainter {
  const _ZonePainter({required this.inset, required this.color});

  final double inset;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    void dashed(Offset a, Offset b) {
      final length = (b - a).distance;
      if (length <= 0) return;
      final step = (b - a) / length;
      for (var d = 0.0; d < length; d += 6) {
        canvas.drawLine(
          a + step * d,
          a + step * math.min(d + 3, length),
          paint,
        );
      }
    }

    dashed(r.topLeft, r.topRight);
    dashed(r.bottomLeft, r.bottomRight);
    dashed(r.topLeft, r.bottomLeft);
    dashed(r.topRight, r.bottomRight);
  }

  @override
  bool shouldRepaint(_ZonePainter old) =>
      old.inset != inset || old.color != color;
}
