import 'dart:isolate';
import 'dart:typed_data';

import '../domain/deck_archive/deck_archive.dart';
import '../domain/game/game_id.dart';
import '../domain/ports/deck_transfer.dart';
import 'deck_archive_codec.dart';

/// [DeckArchiveCodec] du desktop (FT-121) : écriture et lecture dans un
/// isolate, l'interface ne gèle pas sur un gros deck (décodage et
/// réencodage des images).
class IsolateDeckCodec implements DeckArchiveCodec {
  const IsolateDeckCodec();

  @override
  Future<Uint8List> encode(DeckArchive deck) =>
      Isolate.run(() => encodeDeckArchive(deck));

  @override
  Future<DeckArchive> decode(Uint8List bytes, {required Set<GameId> games}) =>
      Isolate.run(() => decodeDeckArchive(bytes, games: games));
}
