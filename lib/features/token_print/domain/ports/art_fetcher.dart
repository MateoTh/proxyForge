import 'dart:typed_data';

/// Port : octets de l'illustration (`art_crop`, cards.scryfall.io). Lève un
/// `SourceError` en cas d'échec.
abstract interface class ArtFetcher {
  Future<Uint8List> fetch(Uri url);
}
