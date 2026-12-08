import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import 'virtual_files.dart';

/// Persistance du web **au mieux** (QA EN-005, constats 1 et 2) : une
/// IndexedDB refusée (données de site bloquées par une stratégie
/// d'entreprise, navigation privée stricte) ou une écriture en échec (quota)
/// ne bloquent ni le démarrage ni l'appelant. Les fichiers restent dans
/// `VirtualFiles` pour la visite ; seule leur conservation est perdue.
///
/// Un chargement refusé passe en mode [degraded] : plus aucune écriture
/// n'est tentée (elles échoueraient toutes).
class BestEffortBlobs implements PersistentBlobs {
  BestEffortBlobs(this._inner, {void Function(Object error)? onError})
    : _onError = onError ?? _log;

  final PersistentBlobs _inner;
  final void Function(Object error) _onError;
  bool _degraded = false;

  /// `true` : IndexedDB indisponible, rien n'est conservé d'une visite à
  /// l'autre.
  bool get degraded => _degraded;

  static void _log(Object error) =>
      debugPrint('proxyforge : persistance indisponible ($error)');

  @override
  Future<Map<String, Uint8List>> loadAll() async {
    try {
      return await _inner.loadAll();
    } on Object catch (e) {
      _degraded = true;
      _onError(e);
      return const {};
    }
  }

  @override
  Future<void> put(String key, Uint8List bytes) =>
      _guard(() => _inner.put(key, bytes));

  @override
  Future<void> remove(String key) => _guard(() => _inner.remove(key));

  Future<void> _guard(Future<void> Function() action) async {
    if (_degraded) return;
    try {
      await action();
    } on Object catch (e) {
      _onError(e);
    }
  }
}
