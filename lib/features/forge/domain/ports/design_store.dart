import 'package:equatable/equatable.dart';

import '../models/design.dart';
import '../game/game_id.dart';

/// Une image à cadrer : le fichier choisi et le rectangle retenu.
class DesignSource extends Equatable {
  const DesignSource({required this.path, required this.rect});

  final String path;
  final CropRect rect;

  @override
  List<Object?> get props => [path, rect];
}

/// Port : « Mes designs » sur disque (FT-077), hors cache. Le magasin donne
/// les ids et les dates ; toute écriture tient l'index à jour.
abstract interface class DesignStore {
  /// Les designs dont les fichiers existent ; vide si l'index manque ou est
  /// illisible.
  Future<List<Design>> load();

  /// Dimensions d'un PNG / JPEG lisible, sinon `null`.
  Future<ImageSize?> measure(String path);

  /// Cadre, enregistre les images et ajoute le design.
  Future<Design> add({
    required String name,
    required String identity,
    required String cardName,
    required DesignSource front,
    DesignSource? back,
    GameId game = GameId.magic,
  });

  /// Nouvelles images (nouvel id de fichiers), anciennes supprimées.
  Future<Design> replaceImage(
    Design design, {
    required DesignSource front,
    DesignSource? back,
  });

  Future<Design> rename(Design design, String name);

  Future<void> remove(Design design);
}
