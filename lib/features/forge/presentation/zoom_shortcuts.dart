import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Garde d'Espace (FT-084) : la touche n'ouvre ni ne ferme la vue grande
/// carte quand le focus est dans un champ de texte — elle y tape une espace.
bool zoomShortcutAllowed([FocusNode? node]) {
  final focus = node ?? FocusManager.instance.primaryFocus;
  final context = focus?.context;
  if (context == null) return true;
  if (context.widget is EditableText) return false;
  return context.findAncestorWidgetOfExactType<EditableText>() == null &&
      context.findAncestorStateOfType<EditableTextState>() == null;
}

/// Espace de la vue grande carte : un appui, pas la répétition d'une touche
/// maintenue (sinon la vue s'ouvre et se ferme en boucle).
const zoomSpace = SingleActivator(
  LogicalKeyboardKey.space,
  includeRepeats: false,
);

/// Répétition d'Espace maintenu : absorbée là où Espace ouvre ou ferme la
/// vue, pour qu'elle n'active pas la tuile ou le bouton focalisé à la place.
class ZoomSpaceRepeat extends ShortcutActivator {
  const ZoomSpaceRepeat();

  @override
  Iterable<LogicalKeyboardKey> get triggers => const [LogicalKeyboardKey.space];

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      event is KeyRepeatEvent && event.logicalKey == LogicalKeyboardKey.space;

  @override
  String debugDescribeKeys() => 'Space (repeat)';
}
