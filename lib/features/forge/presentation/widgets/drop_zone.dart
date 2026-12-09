import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'forge_buttons.dart';

/// Zone de dépôt `.txt`, fond `sf`, bordure en tirets. FT-092 (R1) : une
/// ligne de 64 — icône, texte, bouton « Choisir un fichier… » à droite,
/// tirets `fg3`. [compact] : l'ancienne ligne de 56 centrée, tirets `bd`,
/// gardée pour la phase Erreur du web jusqu'à son lot.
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
    if (!compact) return _line(c);
    final title = Text.rich(
      TextSpan(
        text: 'Déposez une decklist ',
        children: [
          TextSpan(
            text: '.txt',
            style: ForgeText.mono(12.5, color: c.fg1),
          ),
          const TextSpan(text: ' ici'),
        ],
      ),
      style: ForgeText.ui(13, color: c.fg3),
    );
    final button = ForgeSecondaryButton(
      label: 'Choisir un fichier…',
      height: 30,
      onPressed: onPick,
    );

    return DropTarget(
      onDragDone: _onDragDone,
      child: CustomPaint(
        painter: _DashedBorderPainter(color: c.bd),
        child: Container(
          height: 56,
          decoration: BoxDecoration(color: c.sf),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 14,
            children: [
              Icon(ForgeIcons.fileUp, size: 20, color: c.fg4),
              title,
              button,
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(ForgeColors c) => DropTarget(
    onDragDone: _onDragDone,
    child: CustomPaint(
      // Par-dessus le fond : sous lui, les tirets ne se voient pas.
      foregroundPainter: _DashedBorderPainter(color: c.fg3),
      child: Container(
        height: 64,
        padding: const EdgeInsets.only(left: 16, right: 10),
        color: c.sf,
        child: Row(
          spacing: 14,
          children: [
            Icon(ForgeIcons.fileUp, size: 20, color: c.fg3),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Déposez une decklist ',
                  children: [
                    TextSpan(
                      text: '.txt',
                      style: ForgeText.mono(ForgeSize.caption, color: c.fg1),
                    ),
                    const TextSpan(text: ' ici'),
                  ],
                ),
                style: ForgeText.ui(
                  ForgeSize.body,
                  color: c.fg1,
                  height: ForgeSize.lineHeight,
                ),
              ),
            ),
            ForgeSecondaryButton.flat(
              label: 'Choisir un fichier…',
              onPressed: onPick,
            ),
          ],
        ),
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  /// FT-091 : la zone de dépôt est carrée (rayon 0).
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRect((Offset.zero & size).deflate(.5));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 4), paint);
        distance += 8;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}

/// Séparateur « ou coller la decklist » : traits `bd`, texte 12 `fg3`
/// (FT-092, R1).
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 12,
      children: [
        Expanded(child: Container(height: 1, color: c.bd)),
        Text(
          'ou coller la decklist',
          style: ForgeText.ui(
            ForgeSize.caption,
            color: c.fg3,
            height: ForgeSize.lineHeight,
          ),
        ),
        Expanded(child: Container(height: 1, color: c.bd)),
      ],
    );
  }
}

/// Champ decklist. [DecklistField.forge] (FT-092, R1 / R2 / X1) : mono
/// 14 / 1,7, marges 14 / 16, quatre lignes d'exemple, prend la hauteur
/// qu'on lui donne ; bordure 1 px `bd` (vide), `fg1` (rempli) ou `er`
/// ([error]), 2 px au focus.
///
/// Constructeur par défaut : l'ancienne métrique (mono 12.5 / 1.55, hauteur
/// fixe, bordure `fg1` de 2 px une fois rempli), gardée pour la phase Erreur
/// du web jusqu'à son lot.
class DecklistField extends StatefulWidget {
  const DecklistField({
    super.key,
    required double this.height,
    required this.text,
    required this.onChanged,
    this.focusNode,
  }) : forge = false,
       error = false;

  const DecklistField.forge({
    super.key,
    required this.text,
    required this.onChanged,
    this.focusNode,
    this.error = false,
  }) : forge = true,
       height = null;

  /// `null` : toute la hauteur disponible.
  final double? height;
  final String text;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;
  final bool forge;

  /// X1 : aucune carte reconnue.
  final bool error;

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
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: color, width: width),
    );
    if (widget.forge) {
      final state = widget.error ? c.er : (filled ? c.fg1 : c.bd);
      return TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: ForgeText.mono(
          ForgeSize.body,
          color: c.fg1,
          height: ForgeSize.fieldLineHeight,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: c.sf,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          hintText: decklistHintLines.join('\n'),
          hintStyle: ForgeText.mono(
            ForgeSize.body,
            color: c.fg3,
            height: ForgeSize.fieldLineHeight,
          ),
          // La dernière ligne d'exemple ne tient pas toujours sur une ligne :
          // elle passe à la ligne, jamais coupée (charte, règle 7).
          hintMaxLines: decklistHintLines.length * 2,
          enabledBorder: border(state, 1),
          focusedBorder: border(widget.error ? c.er : c.fg1, 2),
        ),
      );
    }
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
          enabledBorder: filled ? border(c.fg1, 2) : border(c.bd, 1),
          focusedBorder: border(c.fg1, 2),
        ),
      ),
    );
  }
}
