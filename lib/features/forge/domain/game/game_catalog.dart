import 'game.dart';
import 'game_id.dart';

/// Les jeux disponibles dans cette build (EN-006). Les racines de
/// composition (desktop, mobile, web) y déclarent comment construire chacun.
class GameCatalog {
  GameCatalog(this._builders);

  final Map<GameId, Game Function()> _builders;

  /// FT-114 : chaque jeu n'est construit qu'une fois, pour que ses mémos de
  /// session (TCGdex) survivent à un aller-retour du sélecteur.
  final Map<GameId, Game> _built = {};

  /// Jeux construisibles, dans l'ordre de [GameId].
  List<GameId> get available => [
    for (final id in GameId.values)
      if (_builders.containsKey(id)) id,
  ];

  /// Lève une `UnimplementedError` pour un jeu pas encore construit.
  Game of(GameId id) {
    final build = _builders[id];
    if (build == null) {
      throw UnimplementedError('Jeu non disponible : ${id.name}');
    }
    return _built.putIfAbsent(id, build);
  }
}
