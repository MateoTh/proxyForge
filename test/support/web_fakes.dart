import 'dart:typed_data';

import 'package:proxyforge/features/forge/data/web/browser_bindings.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';

/// EN-005 : stockage persistant en mémoire, à la place d'IndexedDB.
class MemoryBlobs implements PersistentBlobs {
  MemoryBlobs([Map<String, Uint8List>? initial]) : entries = {...?initial};

  final Map<String, Uint8List> entries;

  /// Fait échouer chaque `put` (quota plein, base fermée…).
  bool failWrites = false;

  /// Fait échouer le chargement (IndexedDB refusée : données de site
  /// bloquées, navigation privée stricte).
  bool failLoad = false;
  int puts = 0;

  @override
  Future<Map<String, Uint8List>> loadAll() async {
    if (failLoad) throw StateError('IndexedDB refusée');
    return {...entries};
  }

  @override
  Future<void> put(String key, Uint8List bytes) async {
    puts++;
    if (failWrites) throw StateError('quota');
    entries[key] = bytes;
  }

  @override
  Future<void> remove(String key) async => entries.remove(key);
}

/// EN-005 : navigateur factice — téléchargements et onglets relevés.
class FakeBrowserFiles implements BrowserFiles {
  final downloads = <(String name, Uint8List bytes, String mime)>[];
  final tabs = <(Uint8List bytes, String mime)>[];

  /// FT-110 : liens ouverts dans un nouvel onglet.
  final urls = <String>[];

  /// `false` : le navigateur bloque les nouveaux onglets.
  bool allowTabs = true;

  @override
  void download(String name, Uint8List bytes, String mime) =>
      downloads.add((name, bytes, mime));

  @override
  bool openInTab(Uint8List bytes, String mime) {
    if (!allowTabs) return false;
    tabs.add((bytes, mime));
    return true;
  }

  @override
  bool openUrl(String url) {
    if (!allowTabs) return false;
    urls.add(url);
    return true;
  }
}

BrowserBindings fakeBindings({MemoryBlobs? blobs, FakeBrowserFiles? files}) =>
    BrowserBindings(
      blobs: blobs ?? MemoryBlobs(),
      files: files ?? FakeBrowserFiles(),
    );
