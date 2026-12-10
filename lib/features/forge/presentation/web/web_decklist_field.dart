import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import '../widgets/game_scope.dart';

/// FT-089 : champ de la carte decklist web. Même synchronisation que
/// `DecklistField` (le texte suit le Cubit sans perdre le curseur), sans
/// bordure propre : la carte la porte. FT-105 : mono `body` / 1,7, texte
/// `fg1`, marges 12 × 14, indication sur 4 lignes.
class WebDecklistField extends StatefulWidget {
  const WebDecklistField({
    super.key,
    required this.text,
    required this.height,
    required this.onChanged,
    this.focusNode,
    this.hint,
    this.compact = false,
  });

  /// `null` : l'aide du jeu courant (FT-114).
  final String? hint;

  /// Téléphone : `caption`, pour que les lignes d'exemple tiennent.
  final bool compact;

  final String text;
  final double height;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  @override
  State<WebDecklistField> createState() => _WebDecklistFieldState();
}

class _WebDecklistFieldState extends State<WebDecklistField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );

  @override
  void didUpdateWidget(WebDecklistField old) {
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
    TextStyle mono(Color color) => widget.compact
        ? ForgeText.mono(
            ForgeSize.caption,
            color: color,
            height: ForgeSize.fieldLineHeight,
          )
        : ForgeText.mono(
            ForgeSize.body,
            color: color,
            height: ForgeSize.fieldLineHeight,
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
        style: mono(c.fg1),
        decoration: InputDecoration(
          hintText: widget.hint ?? GameScope.copyOf(context).placeholder,
          hintMaxLines: 4,
          hintStyle: mono(c.fg3),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          isCollapsed: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
