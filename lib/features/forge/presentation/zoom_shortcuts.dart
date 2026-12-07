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
