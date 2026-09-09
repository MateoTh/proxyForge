import 'package:flutter/material.dart';

import '../../domain/models/deck_entry.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'skeleton.dart';

/// Panneau « Choisir le dos » (FT-022, planche B) : même gabarit que le
/// panneau d'impressions ; « Aucun — simple face » puis les jetons cochés,
/// sauf le recto ouvert et les jetons déjà double face.
class BackPickerPanel extends StatelessWidget {
  const BackPickerPanel({
    super.key,
    required this.preview,
    required this.front,
    required this.thumbnailImage,
    required this.onClose,
    required this.onSelect,
  });

  static const double height = 316;

  final PreviewState preview;
  final CardKey front;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onClose;
  final void Function(CardKey? back) onSelect;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final card = preview.cardFor(front);
    final qty = preview.primaryPairing(front)?.qty ?? card?.qty ?? 1;
    final choices = preview.backChoices(front);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border(top: BorderSide(color: c.hl)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24191E25),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 28, right: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hl)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    backPickerTitle(card?.name ?? ''),
                    overflow: TextOverflow.ellipsis,
                    style: ForgeText.ui(
                      16,
                      color: c.fg1,
                      weight: FontWeight.w600,
                    ).copyWith(letterSpacing: -.16),
                  ),
                ),
                Text.rich(
                  TextSpan(
                    style: ForgeText.ui(13, color: c.fg3),
                    children: [
                      TextSpan(
                        text: '× $qty',
                        style: ForgeText.mono(12, color: c.fg3),
                      ),
                      TextSpan(text: qty == 1 ? ' carte' : ' cartes'),
                    ],
                  ),
                ),
                SizedBox.square(
                  dimension: 32,
                  child: IconButton(
                    key: ForgeKeys.backPickerClose,
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(ForgeIcons.x, size: 18, color: c.fg3),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
              itemCount: choices.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return _NoneTile(onTap: () => onSelect(null));
                }
                final choice = choices[i - 1];
                return _ChoiceTile(
                  key: ForgeKeys.backChoice(choice.token.key),
                  choice: choice,
                  thumbnailImage: thumbnailImage,
                  onTap: () => onSelect(choice.token.key),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoneTile extends StatelessWidget {
  const _NoneTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: ForgeKeys.backPickerNone,
        onTap: onTap,
        child: SizedBox(
          width: 117,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Peint au-dessus du fond `sf` du conteneur, sinon les tirets
              // sont couverts.
              CustomPaint(
                foregroundPainter: _DashedBorder(color: c.bd, radius: 8),
                child: Container(
                  height: 164,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: c.sf,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 10,
                    children: [
                      Icon(ForgeIcons.card, size: 22, color: c.fg4),
                      Text(
                        noBackLabel,
                        textAlign: TextAlign.center,
                        style: ForgeText.ui(13, color: c.fg3, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatefulWidget {
  const _ChoiceTile({
    super.key,
    required this.choice,
    required this.thumbnailImage,
    required this.onTap,
  });

  final BackChoice choice;
  final ThumbnailImage thumbnailImage;
  final VoidCallback onTap;

  @override
  State<_ChoiceTile> createState() => _ChoiceTileState();
}

class _ChoiceTileState extends State<_ChoiceTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final choice = widget.choice;
    final card = choice.token.card;
    final ring = choice.selected || _hover;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 117,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              Container(
                height: 164,
                margin: const EdgeInsets.only(bottom: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: ring ? c.pr : c.hl,
                      spreadRadius: ring ? 2 : 1,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: c.hl),
                      if (card.thumbnailUrl case final url?)
                        Image(
                          image: widget.thumbnailImage(url),
                          fit: BoxFit.cover,
                          frameBuilder: (context, child, frame, wasSync) =>
                              frame == null && !wasSync
                              ? const SkeletonBox(radius: 0)
                              : child,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      if (choice.selected)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.pr,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              backSelectedLabel,
                              style: ForgeText.ui(
                                11,
                                color: Colors.white,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                card.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w500),
              ),
              Text(
                cardCode(card.set, card.number),
                style: ForgeText.mono(12, color: c.fg3),
              ),
              if (choice.busyWith case final busy?)
                Text(
                  busyWithLabel(busy),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(12, color: c.fg3),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cadre pointillé `bd` de la tuile « Aucun ».
class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(.5, .5, size.width - 1, size.height - 1),
          Radius.circular(radius),
        ),
      );
    const dash = 4.0;
    const gap = 3.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}
