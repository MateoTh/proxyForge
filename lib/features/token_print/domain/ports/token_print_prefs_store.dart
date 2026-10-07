import '../models/token_print_prefs.dart';

/// Port : préférences d'impression persistées. `load` ne lève jamais :
/// préférences par défaut si rien n'est lisible.
abstract interface class TokenPrintPrefsStore {
  Future<TokenPrintPrefs> load();

  Future<void> save(TokenPrintPrefs prefs);
}
