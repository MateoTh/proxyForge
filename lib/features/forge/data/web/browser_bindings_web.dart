// EN-005 AC-6 : liaisons navigateur en `dart:js_interop` (SDK, aucune
// dépendance ajoutée) — IndexedDB pour `/support/`, Blob pour les
// téléchargements et les onglets. Compilé pour le web seulement (import
// conditionnel de browser_bindings.dart).
import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'browser_bindings.dart';
import 'virtual_files.dart';

BrowserBindings createBrowserBindings() =>
    BrowserBindings(blobs: IndexedDbBlobs(), files: const BlobBrowserFiles());

// --- IndexedDB ---------------------------------------------------------

@JS('indexedDB')
external _IdbFactory get _indexedDB;

extension type _IdbFactory._(JSObject _) implements JSObject {
  external _IdbOpenRequest open(String name, int version);
}

extension type _IdbRequest._(JSObject _) implements JSObject {
  external JSAny? get result;
  external JSAny? get error;
  external set onsuccess(JSFunction f);
  external set onerror(JSFunction f);
}

extension type _IdbOpenRequest._(JSObject _) implements _IdbRequest {
  external set onupgradeneeded(JSFunction f);
  external set onblocked(JSFunction f);
}

extension type _DomStringList._(JSObject _) implements JSObject {
  external bool contains(String name);
}

extension type _IdbDatabase._(JSObject _) implements JSObject {
  external _DomStringList get objectStoreNames;
  external _IdbObjectStore createObjectStore(String name);
  external _IdbTransaction transaction(JSString storeName, String mode);
}

extension type _IdbTransaction._(JSObject _) implements JSObject {
  external _IdbObjectStore objectStore(String name);
  external JSAny? get error;
  external set oncomplete(JSFunction f);
  external set onerror(JSFunction f);
  external set onabort(JSFunction f);
}

extension type _IdbObjectStore._(JSObject _) implements JSObject {
  external _IdbRequest put(JSAny value, JSAny key);
  external _IdbRequest delete(JSAny key);
  external _IdbRequest getAll();
  external _IdbRequest getAllKeys();
}

/// Base `proxyforge`, magasin `support` : clé = chemin complet, valeur =
/// `Uint8Array`.
class IndexedDbBlobs implements PersistentBlobs {
  IndexedDbBlobs({this.database = 'proxyforge', this.store = 'support'});

  final String database;
  final String store;
  Future<_IdbDatabase>? _db;

  Future<_IdbDatabase> _open() => _db ??= () {
    final completer = Completer<_IdbDatabase>();
    final request = _indexedDB.open(database, 1);
    request.onupgradeneeded = ((JSAny _) {
      final db = request.result! as _IdbDatabase;
      if (!db.objectStoreNames.contains(store)) db.createObjectStore(store);
    }).toJS;
    request.onsuccess = ((JSAny _) {
      if (!completer.isCompleted) {
        completer.complete(request.result! as _IdbDatabase);
      }
    }).toJS;
    request.onerror = ((JSAny _) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('IndexedDB : ${request.error}'));
      }
    }).toJS;
    // QA EN-005 : `blocked` n'est pas un échec — un autre onglet garde une
    // ancienne version ouverte ; `success` ou `error` suit. Rien à faire.
    request.onblocked = ((JSAny _) {}).toJS;
    return completer.future;
  }();

  Future<JSAny?> _get(_IdbRequest request) {
    final completer = Completer<JSAny?>();
    request.onsuccess = ((JSAny _) => completer.complete(request.result)).toJS;
    request.onerror = ((JSAny _) {
      completer.completeError(StateError('IndexedDB : ${request.error}'));
    }).toJS;
    return completer.future;
  }

  Future<void> _write(void Function(_IdbObjectStore store) action) async {
    final db = await _open();
    final tx = db.transaction(store.toJS, 'readwrite');
    final completer = Completer<void>();
    tx.oncomplete = ((JSAny _) => completer.complete()).toJS;
    tx.onerror = ((JSAny _) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('IndexedDB : ${tx.error}'));
      }
    }).toJS;
    tx.onabort = ((JSAny _) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('IndexedDB annulée : ${tx.error}'));
      }
    }).toJS;
    action(tx.objectStore(store));
    return completer.future;
  }

  @override
  Future<Map<String, Uint8List>> loadAll() async {
    final db = await _open();
    final objects = db.transaction(store.toJS, 'readonly').objectStore(store);
    final keys = await _get(objects.getAllKeys());
    final values = await _get(objects.getAll());
    final k = (keys! as JSArray<JSString>).toDart;
    final v = (values! as JSArray<JSUint8Array>).toDart;
    return {
      for (var i = 0; i < k.length && i < v.length; i++)
        k[i].toDart: v[i].toDart,
    };
  }

  @override
  Future<void> put(String key, Uint8List bytes) =>
      _write((s) => s.put(bytes.toJS, key.toJS));

  @override
  Future<void> remove(String key) => _write((s) => s.delete(key.toJS));
}

// --- Blob, téléchargement, onglet ---------------------------------------

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, _BlobOptions options);
}

extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_Blob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('document')
external _Document get _document;

extension type _Document._(JSObject _) implements JSObject {
  external _Anchor createElement(String tag);
  external _Node get body;
}

extension type _Node._(JSObject _) implements JSObject {
  external JSObject appendChild(JSObject child);
}

extension type _Anchor._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external set rel(String value);
  external void click();
  external void remove();
}

@JS('window.open')
external JSObject? _windowOpen(String url, String target);

/// Les URL `blob:` sont révoquées 60 s après leur création (le navigateur a
/// fini de lire le fichier).
class BlobBrowserFiles implements BrowserFiles {
  const BlobBrowserFiles();

  static const Duration revokeAfter = Duration(seconds: 60);

  String _url(Uint8List bytes, String mime) {
    final url = _createObjectUrl(
      _Blob(<JSAny>[bytes.toJS].toJS, _BlobOptions(type: mime)),
    );
    Timer(revokeAfter, () => _revokeObjectUrl(url));
    return url;
  }

  @override
  void download(String name, Uint8List bytes, String mime) {
    final anchor = _document.createElement('a')
      ..href = _url(bytes, mime)
      ..download = name;
    _document.body.appendChild(anchor);
    anchor.click();
    anchor.remove();
  }

  @override
  bool openInTab(Uint8List bytes, String mime) =>
      _windowOpen(_url(bytes, mime), '_blank') != null;

  @override
  bool openUrl(String url) => _windowOpen(url, '_blank') != null;
}
