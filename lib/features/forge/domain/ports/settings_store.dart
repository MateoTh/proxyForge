import '../models/forge_settings.dart';

/// Port : réglages persistés d'un lancement à l'autre (EN-004).
abstract interface class SettingsStore {
  /// Réglages enregistrés, fusionnés champ par champ sur [initial] ; `null`
  /// si rien n'est enregistré ou si le fichier est illisible.
  Future<ForgeSettings?> load({required ForgeSettings initial});

  Future<void> save(ForgeSettings settings);
}
