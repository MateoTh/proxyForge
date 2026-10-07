import 'dart:convert';
import 'dart:io';

import '../domain/models/thermal_settings.dart';
import '../domain/models/token_print_prefs.dart';
import '../domain/ports/token_print_prefs_store.dart';

/// Préférences dans un fichier JSON (FT-070) : écriture `.part` puis
/// renommage ; tout ce qui est absent ou illisible retombe sur les défauts.
class JsonTokenPrintPrefsStore implements TokenPrintPrefsStore {
  const JsonTokenPrintPrefsStore(this.file);

  final File file;

  @override
  Future<TokenPrintPrefs> load() async {
    try {
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return const TokenPrintPrefs();
      final density = ThermalDensity.values.asNameMap()[json['density']];
      final printer = json['printer'];
      final id = printer is Map ? printer['id'] : null;
      final name = printer is Map ? printer['name'] : null;
      return TokenPrintPrefs(
        printer: id is String && name is String
            ? SavedPrinter(id: id, name: name)
            : null,
        density: density ?? ThermalDensity.normal,
      );
    } on Object {
      return const TokenPrintPrefs();
    }
  }

  @override
  Future<void> save(TokenPrintPrefs prefs) async {
    final printer = prefs.printer;
    final body = jsonEncode({
      'printer': ?(printer == null
          ? null
          : {'id': printer.id, 'name': printer.name}),
      'density': prefs.density.name,
    });
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsString(body, flush: true);
    await part.rename(file.path);
  }
}
