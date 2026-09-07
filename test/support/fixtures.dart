import 'dart:convert';
import 'dart:io';

/// Réponse Scryfall enregistrée sous `test/fixtures/scryfall/<name>.json`.
/// Les tests ne touchent jamais le réseau : ces fichiers sont la seule source.
Map<String, Object?> scryfallFixture(String name) {
  final file = File('test/fixtures/scryfall/$name.json');
  return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
}

/// Decklist de référence du script Python.
String referenceDecklist() =>
    File('refs/proxyforge/deck-test.txt').readAsStringSync();
