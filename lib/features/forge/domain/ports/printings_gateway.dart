import '../models/printing.dart';

/// Port : toutes les impressions (toutes langues) d'une carte, par
/// `oracle_id`. `[]` si Scryfall n'en connaît aucune. Lève un `ScryfallError`
/// sinon.
abstract interface class PrintingsGateway {
  Future<List<Printing>> printings(String oracleId);
}
