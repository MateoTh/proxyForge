import '../models/print_settings.dart';
import '../game/game_id.dart';

/// Port (FT-030) : un dos intégré est un asset ; le pipeline lit des fichiers.
/// `materialize` rend le chemin d'une copie sur disque, créée au premier
/// appel.
///
/// FT-114 : le dos « Officiel » dépend du [game]. EN-007 : à n'appeler que
/// pour un dos proposé dans ce jeu (`BackPreset.availableFor`).
abstract interface class BackImageStore {
  Future<String> materialize(BackPreset preset, {GameId game = GameId.magic});
}
