import 'dart:typed_data';

import 'virtual_files.dart';
import 'browser_bindings_stub.dart'
    if (dart.library.js_interop) 'browser_bindings_web.dart'
    as impl;

/// Téléchargement et ouverture de fichiers par le navigateur (EN-005).
abstract interface class BrowserFiles {
  /// Télécharge [bytes] sous [name].
  void download(String name, Uint8List bytes, String mime);

  /// Ouvre [bytes] dans un nouvel onglet ; `false` si le navigateur bloque
  /// la fenêtre.
  bool openInTab(Uint8List bytes, String mime);

  /// FT-110 : ouvre [url] dans un nouvel onglet ; `false` si bloqué.
  bool openUrl(String url);
}

/// Ce que la racine web demande au navigateur (EN-005 AC-6).
class BrowserBindings {
  const BrowserBindings({required this.blobs, required this.files});

  final PersistentBlobs blobs;
  final BrowserFiles files;
}

/// Liaisons réelles : IndexedDB et Blob sur le web ; hors navigateur,
/// `UnsupportedError`.
BrowserBindings createBrowserBindings() => impl.createBrowserBindings();
