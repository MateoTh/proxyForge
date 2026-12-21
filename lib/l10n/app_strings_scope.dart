import 'package:flutter/widgets.dart';

import 'app_strings.dart';

/// Pose les textes d'une langue pour tout le sous-arbre (FT-130). La racine
/// de l'app la place dans `MaterialApp.builder`, au-dessus du navigateur :
/// dialogues et feuilles l'ont aussi (AC-5). Les widgets qui lisent les
/// textes se reconstruisent à la bascule, sans perdre leur état (I4).
class AppStringsScope extends InheritedWidget {
  const AppStringsScope({
    super.key,
    required this.strings,
    required super.child,
  });

  final AppStrings strings;

  static AppStrings? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppStringsScope>()?.strings;

  @override
  bool updateShouldNotify(AppStringsScope oldWidget) =>
      strings.language != oldWidget.strings.language;
}
