import '../features/forge/domain/models/display_language.dart';
import 'app_strings.dart';

/// Le français de l'app, repris au caractère près (FT-130, I1).
class AppStringsFr implements AppStrings {
  const AppStringsFr();

  @override
  DisplayLanguage get language => DisplayLanguage.fr;

  // --- L0 ---------------------------------------------------------------

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get appLanguageLabel => 'Langue de l’app';

  @override
  String get appGroupTitle => 'Application';
}
