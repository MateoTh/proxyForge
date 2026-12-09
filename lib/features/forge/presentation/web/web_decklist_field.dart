import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import 'web_formats.dart';

/// FT-089 : champ de la carte decklist web. Même synchronisation que
/// `DecklistField` (le texte suit le Cubit sans perdre le curseur), sans
/// bordure propre : la carte la porte. Mono 13 / 1,6, padding 12 × 16,
/// indication sur 5 lignes.
class WebDecklistField extends StatefulWidget {
  const WebDecklistField({
    super.key,
    required this.text,
    required this.height,
    required this.onChanged,
    this.focusNode,
  });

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
    return SizedBox(
      height: widget.height,
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: ForgeText.mono(13, color: c.fg2, height: 1.6),
        cursorColor: c.pr,
        decoration: InputDecoration(
          hintText: webDecklistPlaceholder,
          hintMaxLines: 5,
          hintStyle: ForgeText.mono(13, color: c.fg3, height: 1.6),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          isCollapsed: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
