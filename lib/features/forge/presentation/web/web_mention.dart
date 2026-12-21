import 'package:flutter/material.dart';

import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_text.dart';
import '../widgets/game_scope.dart';

/// FT-089 : mention d'usage · Scryfall · Wizards (FT-130 : « pas comme des
/// cartes authentiques » au lieu de « pas pour la revente »). FT-105 :
/// longue (ordinateur), le texte seul en `caption` `fg3` ; courte
/// (téléphone), avec le bouclier.
class WebMention extends StatelessWidget {
  const WebMention.long({super.key}) : short = false;

  const WebMention.short({super.key}) : short = true;

  final bool short;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final text = Text(
      // FT-114 : la source et la marque du jeu courant.
      short
          ? GameScope.copyOf(context).mentionShort
          : GameScope.copyOf(context).mentionLong,
      style: ForgeText.ui(
        ForgeSize.caption,
        color: c.fg3,
        height: ForgeSize.lineHeight,
      ),
    );
    if (!short) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(ForgeIcons.shield, size: 14, color: c.fg3),
        ),
        Expanded(child: text),
      ],
    );
  }
}
