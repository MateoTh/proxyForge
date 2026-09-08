import '../models/printing.dart';

/// Port : toutes les impressions (toutes langues) d'une carte, par
/// `oracle_id`. `[]` si Scryfall n'en connaît aucune. Lève un `ScryfallError`
/// sinon.
abstract interface class PrintingsGateway {
  /// [multilingual] : toutes les langues (défaut) ou l'anglais seul —
  /// ~6× moins de pages pour un terrain de base (FT-008 QA).
  Future<List<Printing>> printings(String oracleId, {bool multilingual = true});
}
