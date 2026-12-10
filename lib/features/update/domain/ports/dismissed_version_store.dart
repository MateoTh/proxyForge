/// Version que l'utilisateur a choisi d'ignorer (FT-115, croix du bandeau).
abstract interface class DismissedVersionStore {
  /// `null` : aucune version ignorée, ou lecture impossible.
  Future<String?> load();

  Future<void> save(String version);
}
