import 'package:flutter/material.dart';

import '../../theme/forge_colors.dart';
import '../../theme/forge_text.dart';

/// Champ decklist mobile (maquette : 210 px, bordure `bd`, rayon 0, fond
/// `sf`, `padding 12 14`, mono 13 / 1.6, texte `fg2`, placeholder `fg4`) ;
/// FT-091 : focus `fg1` 2 px, curseur du thème (`fg1`).
/// Contrôlé par `state.input.text`, comme le champ desktop.
/// Exemple du champ vide (FT-092, repris du champ desktop retiré par
/// FT-107).
const String mobileDecklistPlaceholder =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n…';

class MobileDecklistField extends StatefulWidget {
  const MobileDecklistField({
    super.key,
    required this.text,
    required this.onChanged,
    this.focusNode,
    this.height = 210,
    this.highlighted = false,
  });

  final String text;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  /// `null` : prend la hauteur du parent (FT-101).
  final double? height;

  /// FT-089 : decklist présente (web) — bordure 2 px (FT-091 : `fg1`).
  final bool highlighted;

  @override
  State<MobileDecklistField> createState() => _MobileDecklistFieldState();
}

class _MobileDecklistFieldState extends State<MobileDecklistField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );

  @override
  void didUpdateWidget(MobileDecklistField old) {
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
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: color, width: width),
    );
    final field = TextField(
      controller: _controller,
      focusNode: widget.focusNode,
      onChanged: widget.onChanged,
      maxLines: null,
      expands: true,
      textAlignVertical: TextAlignVertical.top,
      keyboardType: TextInputType.multiline,
      autocorrect: false,
      enableSuggestions: false,
      style: ForgeText.mono(13, color: c.fg2, height: 1.6),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: c.sf,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintText: mobileDecklistPlaceholder,
        hintStyle: ForgeText.mono(13, color: c.fg4, height: 1.6),
        hintMaxLines: 3,
        enabledBorder: widget.highlighted ? border(c.fg1, 2) : border(c.bd, 1),
        focusedBorder: border(c.fg1, 2),
      ),
    );
    final height = widget.height;
    return height == null ? field : SizedBox(height: height, child: field);
  }
}
