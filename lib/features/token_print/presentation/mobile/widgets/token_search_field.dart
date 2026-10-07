import 'package:flutter/material.dart';

import '../../../../forge/presentation/theme/forge_colors.dart';
import '../../../../forge/presentation/theme/forge_text.dart';
import '../token_print_formats.dart';
import '../token_print_keys.dart';

/// Champ « Nom du jeton » (FT-071, maquette rangées 2 et 3) : 48, bordure 1
/// `bd` (2 `pr` avec le focus), radius 12, fond `sf`, loupe 20, croix 44
/// quand il y a du texte. Recherche à la validation clavier.
class TokenSearchField extends StatefulWidget {
  const TokenSearchField({
    super.key,
    required this.query,
    required this.onSubmit,
    required this.onClear,
  });

  /// Requête du Cubit : vidée de l'extérieur (ajout à la série), le champ
  /// se vide aussi.
  final String query;
  final ValueChanged<String> onSubmit;
  final VoidCallback onClear;

  @override
  State<TokenSearchField> createState() => _TokenSearchFieldState();
}

class _TokenSearchFieldState extends State<TokenSearchField> {
  late final _controller = TextEditingController(text: widget.query);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void didUpdateWidget(TokenSearchField old) {
    super.didUpdateWidget(old);
    if (widget.query.isEmpty && old.query.isNotEmpty) _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final focused = _focus.hasFocus;
    return Container(
      key: TokenPrintKeys.searchBox,
      height: 48,
      padding: const EdgeInsets.only(left: 14, right: 2),
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(
          color: focused ? c.pr : c.bd,
          width: focused ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(Icons.search, size: 20, color: c.fg3),
          Expanded(
            child: TextField(
              key: TokenPrintKeys.searchField,
              controller: _controller,
              focusNode: _focus,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              cursorColor: c.pr,
              style: ForgeText.ui(16, color: c.fg1),
              decoration: InputDecoration.collapsed(
                hintText: tokenSearchHint,
                hintStyle: ForgeText.ui(16, color: c.fg4),
              ),
              onSubmitted: widget.onSubmit,
            ),
          ),
          if (_controller.text.isNotEmpty)
            SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: TokenPrintKeys.searchClear,
                padding: EdgeInsets.zero,
                onPressed: () {
                  _controller.clear();
                  widget.onClear();
                },
                icon: Icon(Icons.close, size: 20, color: c.fg3),
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
