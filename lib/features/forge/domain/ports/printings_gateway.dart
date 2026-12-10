import '../models/card_language.dart';
import '../models/printing.dart';

/// Port : toutes les impressions (toutes langues) d'une carte, par
/// `oracle_id`. `[]` si Scryfall n'en connaît aucune. Lève un `ScryfallError`
/// sinon.
abstract interface class PrintingsGateway {
  /// [multilingual] : toutes les langues (défaut) ou l'anglais seul —
  /// ~6× moins de pages pour un terrain de base (FT-008 QA).
  Future<List<Printing>> printings(String identity, {bool multilingual = true});

  /// FT-080 : toutes les langues d'**une** impression (`set:X cn:N lang:any`),
  /// filtrées au numéro exact (`cn:` ne l'est pas sur Scryfall). `[]` si
  /// Scryfall n'en connaît aucune.
  Future<List<Printing>> printLanguages(String set, String number);

  /// FT-080 : les impressions d'une carte dans une langue
  /// (`oracleid:X lang:xx`), la plus récente d'abord, première page. `[]` si
  /// aucune.
  Future<List<Printing>> printingsIn(String identity, CardLanguage language);
}
