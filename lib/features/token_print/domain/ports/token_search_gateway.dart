/// Port : jetons et emblèmes Scryfall dont le nom contient [name], une
/// illustration par résultat (JSON décodé, ordre Scryfall). `[]` si aucun.
/// Lève un `ScryfallError` sinon. Avec [words] (requête française traduite,
/// FT-075), le nom doit contenir chacun de ces mots, dans n'importe quel
/// ordre.
abstract interface class TokenSearchGateway {
  Future<List<Map<String, Object?>>> searchTokens(
    String name, {
    List<String>? words,
  });
}
