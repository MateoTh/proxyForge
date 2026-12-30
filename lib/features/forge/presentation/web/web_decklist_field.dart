import 'package:flutter/material.dart';

import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_motion.dart';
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
    this.highlight,
  });

  /// FT-140 : la ligne de la carte ajoutée, peinte derrière le texte ; la
  /// zone défile jusqu'à elle. `null` : aucune.
  final TextRange? highlight;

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

  final _field = GlobalKey();
  final _scroll = ScrollController();

  /// Haut et hauteur de la ligne en évidence, dans le texte défilé.
  ({double top, double height})? _line;
  double _width = 0;

  static const double _paddingY = 12;

  @override
  void initState() {
    super.initState();
    if (widget.highlight != null) _measureSoon(show: true);
  }

  @override
  void didUpdateWidget(WebDecklistField old) {
    super.didUpdateWidget(old);
    final highlight = widget.highlight;
    if (widget.text != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(
          offset: highlight?.end ?? widget.text.length,
        ),
      );
    }
    if (highlight == null) {
      _line = null;
    } else if (highlight != old.highlight || widget.text != old.text) {
      _line = null;
      _measureSoon(show: true);
    }
  }

  /// La place de la ligne se lit une fois le texte mis en page.
  void _measureSoon({
    bool show = false,
  }) => WidgetsBinding.instance.addPostFrameCallback((_) {
    final highlight = widget.highlight;
    final field = _field.currentState;
    if (!mounted || highlight == null || !_scroll.hasClients) return;
    final editable = field is TextSelectionGestureDetectorBuilderDelegate
        ? (field as TextSelectionGestureDetectorBuilderDelegate)
              .editableTextKey
              .currentState
              ?.renderEditable
        : null;
    final boxes = editable?.getBoxesForSelection(
      TextSelection(baseOffset: highlight.start, extentOffset: highlight.end),
    );
    if (boxes == null || boxes.isEmpty) return;
    final top = boxes.first.top + _scroll.offset;
    final line = (top: top, height: boxes.last.bottom + _scroll.offset - top);
    setState(() => _line = line);
    if (show) _show(line);
  });

  void _show(({double top, double height}) line) {
    final position = _scroll.position;
    final room = position.viewportDimension;
    if (line.top >= position.pixels &&
        line.top + line.height <= position.pixels + room) {
      return;
    }
    final target = (line.top - (room - line.height) / 2).clamp(
      0.0,
      position.maxScrollExtent,
    );
    if (ForgeMotion.reducedOf(context)) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(
        target,
        duration: ForgeMotion.toast,
        curve: ForgeMotion.curve,
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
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
      child: _withHighlight(
        c,
        TextField(
          key: _field,
          scrollController: _scroll,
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
              vertical: _paddingY,
            ),
          ),
        ),
      ),
    );
  }

  Widget _withHighlight(ForgeColors c, Widget field) => LayoutBuilder(
    builder: (context, box) {
      // Une autre largeur coupe les lignes ailleurs.
      if (box.maxWidth != _width) {
        _width = box.maxWidth;
        if (_line != null) _measureSoon();
      }
      final line = _line;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (line != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: _paddingY),
              child: AnimatedBuilder(
                animation: _scroll,
                builder: (context, child) => Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: line.top - _scroll.offset,
                      height: line.height,
                      child: child!,
                    ),
                  ],
                ),
                child: DecoratedBox(
                  key: ForgeKeys.decklistHighlight,
                  decoration: BoxDecoration(
                    color: c.sf2,
                    border: Border(left: BorderSide(color: c.pr, width: 3)),
                  ),
                ),
              ),
            ),
          KeyedSubtree(key: const ValueKey('field'), child: field),
        ],
      );
    },
  );
}
