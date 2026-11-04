/// Port : une impression dans une langue (FT-079), `/cards/{set}/{num}/{lang}`.
abstract interface class LocalizedCardGateway {
  /// JSON Scryfall de l'impression, ou `null` si elle n'existe pas dans
  /// cette langue (404).
  Future<Map<String, Object?>?> localized(
    String set,
    String number,
    String lang,
  );
}
