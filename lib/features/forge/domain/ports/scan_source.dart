import '../models/card_language.dart';

/// Port : image nette d'une impression hors anglais quand Scryfall n'a que
/// de la basse définition (FT-082, Gatherer). Jamais d'exception : `null`
/// quand il n'y a rien (page absente, réseau, langue non gérée).
abstract interface class ScanSource {
  /// [name] : nom anglais (slug) ; [printedName] : nom imprimé, pour refuser
  /// une page retombée sur une autre langue.
  Future<Uri?> scan({
    required String set,
    required String number,
    required CardLanguage language,
    required String name,
    String? printedName,
  });
}
