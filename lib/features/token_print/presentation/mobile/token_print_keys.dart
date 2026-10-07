import 'package:flutter/widgets.dart';

/// Clés de test de l'Accueil et de l'impression thermique de jetons.
abstract final class TokenPrintKeys {
  static const deckEntry = Key('tokenPrint.home.deck');
  static const tokensEntry = Key('tokenPrint.home.tokens');
  static const printerStatus = Key('tokenPrint.home.printerStatus');

  /// Coquille technique de « Jetons thermiques » (FT-070, remplie par FT-071).
  static const tokensShell = Key('tokenPrint.shell');
}
