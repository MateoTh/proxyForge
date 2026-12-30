/// Port de données : l'API TCGdex v2 (FT-112), réponses JSON brutes. Lève un
/// `SourceError` sur réseau coupé, 5xx ou délai dépassé.
abstract interface class TcgdexGateway {
  /// Identifiants des extensions dont l'abréviation officielle est [code]
  /// (`OBF` → `[sv03]` ; `30C` → `[30th, 30th-c]`) ; `[]` si aucune.
  Future<List<String>> setIdsForCode(String code);

  /// Une extension (`/v2/en/sets/<id>`), `null` si inconnue.
  Future<Map<String, Object?>?> set(String id);

  /// Une carte dans une langue (`/v2/<lang>/sets/<set>/<numéro>`), `null` si
  /// inconnue dans cette langue.
  Future<Map<String, Object?>?> card(String lang, String setId, String number);

  /// Les cartes anglaises dont le nom **contient** [name], casse ignorée
  /// (GraphQL `cards(filters:{name})`), avec PV, attaques, talents, image et
  /// extension ; `[]` si aucune.
  Future<List<Map<String, Object?>>> cardsNamed(String name);
}

/// Port de données : les listes complètes de TCGdex (FT-140), pour chercher
/// une carte par le début de son nom. Une seule tentative : la recherche
/// propose « Réessayer ».
abstract interface class TcgdexListGateway {
  /// Toutes les cartes de [lang] (`id`, `localId`, `name`, `image`).
  Future<List<Map<String, Object?>>> cardList(String lang);

  /// Toutes les extensions, avec leur date de sortie et leur série.
  Future<List<Map<String, Object?>>> setList();
}
