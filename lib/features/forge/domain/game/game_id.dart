/// Les jeux de cartes que proxyforge sait (ou saura) forger (EN-006), dans
/// l'ordre du sélecteur de l'accueil.
///
/// Un jeu déclaré ici n'existe pour l'utilisateur que s'il est inscrit au
/// `GameCatalog` d'une racine de composition. EN-007 déclare `lorcana`,
/// `onePiece`, `yugioh` et `riftbound` ; chacun est inscrit par sa FT
/// (FT-116 à FT-119).
enum GameId { magic, pokemon, lorcana, onePiece, yugioh, riftbound }
