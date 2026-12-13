import 'dart:typed_data';

import '../deck_archive/deck_archive.dart';
import '../game/game_id.dart';

/// Port : écriture et lecture d'un deck complet en ZIP (FT-121). La lecture
/// lève `DeckArchiveException` ; sur desktop elle tourne hors du fil de
/// l'interface.
/// Type MIME d'un deck complet exporté (FT-121).
const String deckArchiveMimeType = 'application/zip';

abstract interface class DeckArchiveCodec {
  Future<Uint8List> encode(DeckArchive deck);

  Future<DeckArchive> decode(Uint8List bytes, {required Set<GameId> games});
}

/// Port : enregistrer un fichier produit par l'app (FT-121) — fenêtre
/// d'enregistrement sur desktop, téléchargement sur le web. Rend le chemin
/// écrit (desktop) ou le nom téléchargé (web) ; `null` si annulé.
abstract interface class DeckFileSaver {
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  });
}
