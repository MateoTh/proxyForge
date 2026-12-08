import 'dart:convert';

import '../../domain/models/forge_settings.dart';
import '../../domain/ports/settings_store.dart';
import '../json_settings_store.dart';
import 'virtual_files.dart';

/// Réglages du web (EN-005 AC-5) dans `/support/settings.json` (persisté),
/// lus comme sur disque ([readSettingsJson]).
class WebSettingsStore implements SettingsStore {
  const WebSettingsStore(this.files);

  static const String path = '/support/settings.json';

  final VirtualFiles files;

  @override
  Future<ForgeSettings?> load({required ForgeSettings initial}) =>
      readSettingsJson(
        () async => utf8.decode(files.read(path)),
        initial: initial,
        exists: (p) async {
          try {
            return files.exists(p);
          } on ArgumentError {
            return false;
          }
        },
      );

  @override
  Future<void> save(ForgeSettings settings) =>
      files.write(path, utf8.encode(encodeSettingsJson(settings)));
}
