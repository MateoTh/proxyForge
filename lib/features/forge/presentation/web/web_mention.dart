import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import 'web_formats.dart';

/// FT-089 : mention « usage personnel · Scryfall · Wizards ». Longue
/// (ordinateur) : pied pleine largeur, filet haut `bd`, min-h 44, marges
/// [padX]. Courte (téléphone) : en bas du contenu, sans filet.
class WebMention extends StatelessWidget {
  const WebMention.long({super.key, required double this.padX}) : short = false;

  const WebMention.short({super.key}) : short = true, padX = null;

  final bool short;
  final double? padX;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final row = Row(
      crossAxisAlignment: short
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: short ? 8 : 10,
      children: [
        Padding(
          padding: EdgeInsets.only(top: short ? 1 : 0),
          child: Icon(ForgeIcons.shield, size: 14, color: c.fg3),
        ),
        Expanded(
          child: Text(
            short ? webMentionShort : webMentionLong,
            style: ForgeText.ui(12, color: c.fg3, height: 1.45),
          ),
        ),
      ],
    );
    if (short) return row;
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: EdgeInsets.symmetric(horizontal: padX!, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.bd)),
      ),
      alignment: Alignment.centerLeft,
      child: row,
    );
  }
}
