import 'package:flutter/widgets.dart';

import '../../domain/game/card_format.dart';

/// Le format de carte du jeu courant (EN-006), pour les vignettes, les
/// squelettes et la grille de l'écran En cours. Sans portée au-dessus (un
/// widget testé seul), le format Magic.
class CardFormatScope extends InheritedWidget {
  const CardFormatScope({
    required this.format,
    required super.child,
    super.key,
  });

  final CardFormat format;

  static CardFormat of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CardFormatScope>()?.format ??
      CardFormat.magic;

  @override
  bool updateShouldNotify(CardFormatScope oldWidget) =>
      format != oldWidget.format;
}
