import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// Zone de dépôt `.txt` : h 124 (ou 56 compacte, écran Erreur), bordure
/// `bd` en tirets, radius 12, fond `sf`.
class DropZone extends StatelessWidget {
  const DropZone({
    super.key,
    required this.compact,
    required this.onPick,
    required this.onDropped,
  });

  final bool compact;
  final VoidCallback onPick;
  final void Function(String name, String text) onDropped;

  Future<void> _onDragDone(DropDoneDetails details) async {
    final file = details.files.firstOrNull;
    if (file == null) return;
    onDropped(file.name, await file.readAsString());
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final title = Text.rich(
      TextSpan(
        text: 'Déposez une decklist ',
        children: [
          TextSpan(
            text: '.txt',
            style: ForgeText.mono(compact ? 12.5 : 13, color: c.fg1),
          ),
          const TextSpan(text: ' ici'),
        ],
      ),
      style: compact
          ? ForgeText.ui(13, color: c.fg3)
          : ForgeText.ui(14, color: c.fg1, weight: FontWeight.w500),
    );
    final button = ForgeSecondaryButton(
      label: 'Choisir un fichier…',
      icon: compact ? null : ForgeIcons.folder,
      height: compact ? 30 : 32,
      onPressed: onPick,
    );

    return DropTarget(
      onDragDone: _onDragDone,
      child: CustomPaint(
        painter: _DashedBorderPainter(color: c.bd, radius: 12),
        child: Container(
          height: compact ? 56 : 124,
          decoration: BoxDecoration(
            color: c.sf,
            borderRadius: BorderRadius.circular(12),
          ),
          child: compact
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 14,
                  children: [
                    Icon(ForgeIcons.fileUp, size: 20, color: c.fg4),
                    title,
                    button,
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 10,
                  children: [
                    Icon(ForgeIcons.fileUp, size: 28, color: c.fg4),
                    title,
                    button,
                  ],
                ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(.5);
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 4), paint);
        distance += 8;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

/// Séparateur « ou coller la decklist » : traits `hl`, texte 12 `fg4`.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 12,
      children: [
        Expanded(child: Container(height: 1, color: c.hl)),
        Text('ou coller la decklist', style: ForgeText.ui(12, color: c.fg4)),
        Expanded(child: Container(height: 1, color: c.hl)),
      ],
    );
  }
}

/// Champ de saisie mono 12.5 / 1.55 ; vide : bordure `bd` + placeholder ;
/// rempli : bordure `pr` + anneau intérieur.
class DecklistField extends StatefulWidget {
  const DecklistField({
    super.key,
    required this.height,
    required this.text,
    required this.onChanged,
    this.focusNode,
  });

  final double height;
  final String text;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  static const placeholder =
      '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n…';

  @override
  State<DecklistField> createState() => _DecklistFieldState();
}

class _DecklistFieldState extends State<DecklistField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );

  @override
  void didUpdateWidget(DecklistField old) {
    super.didUpdateWidget(old);
    if (widget.text != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(offset: widget.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final filled = widget.text.trim().isNotEmpty;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );
    return SizedBox(
      height: widget.height,
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: ForgeText.mono(12.5, color: c.fg2, height: 1.55),
        cursorColor: c.pr,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: c.sf,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          hintText: DecklistField.placeholder,
          hintStyle: ForgeText.mono(12.5, color: c.fg4, height: 1.55),
          hintMaxLines: 3,
          enabledBorder: filled ? border(c.pr, 2) : border(c.bd, 1),
          focusedBorder: border(c.pr, 2),
        ),
      ),
    );
  }
}
