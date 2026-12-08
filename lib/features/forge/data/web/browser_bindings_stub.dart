import 'browser_bindings.dart';

/// Hors navigateur (VM, natif) : pas d'IndexedDB ni de Blob.
BrowserBindings createBrowserBindings() =>
    throw UnsupportedError('liaisons navigateur : web seulement');
