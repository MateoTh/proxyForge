import 'dart:typed_data';

import '../../domain/ports/deck_transfer.dart';
import 'browser_bindings.dart';

/// Enregistrement web (FT-121) : téléchargement par le navigateur ; rend le
/// nom du fichier.
class BrowserDeckSaver implements DeckFileSaver {
  const BrowserDeckSaver(this.browser);

  final BrowserFiles browser;

  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    browser.download(name, bytes, mimeType);
    return name;
  }
}
