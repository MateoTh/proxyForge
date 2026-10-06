/// Port : jetons et emblèmes Scryfall dont le nom contient [name], une
/// illustration par résultat (JSON décodé, ordre Scryfall). `[]` si aucun.
/// Lève un `ScryfallError` sinon.
abstract interface class TokenSearchGateway {
  Future<List<Map<String, Object?>>> searchTokens(String name);
}
