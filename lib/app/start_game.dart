import '../features/forge/domain/game/game_id.dart';

/// Jeu de départ (FT-112, essais) : Magic, sauf
/// `--dart-define=PROXYFORGE_GAME=pokemon`. Le sélecteur de l'accueil
/// (FT-114) le remplacera.
GameId startGame() {
  const name = String.fromEnvironment('PROXYFORGE_GAME', defaultValue: 'magic');
  return GameId.values.asNameMap()[name] ?? GameId.magic;
}
