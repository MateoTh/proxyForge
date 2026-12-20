import '../features/forge/domain/models/display_language.dart';
import 'app_strings.dart';

/// The app in English (FT-130). Glossary: specs/active/FT-130 § Glossaire.
class AppStringsEn implements AppStrings {
  const AppStringsEn();

  @override
  DisplayLanguage get language => DisplayLanguage.en;

  // --- L0 ---------------------------------------------------------------

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appLanguageLabel => 'App language';

  @override
  String get appGroupTitle => 'App';
}
