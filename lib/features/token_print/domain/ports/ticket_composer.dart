import 'dart:typed_data';

import '../models/mono_bitmap.dart';
import '../models/token_art.dart';

/// Port : le ticket mini-carte d'un jeton, prêt pour la tête thermique.
/// Lève `TicketFailure` si l'illustration est illisible.
abstract interface class TicketComposer {
  Future<MonoBitmap> compose(TokenArt art, Uint8List artBytes);
}

class TicketFailure implements Exception {
  const TicketFailure(this.message);

  final String message;

  @override
  String toString() => 'TicketFailure: $message';
}
