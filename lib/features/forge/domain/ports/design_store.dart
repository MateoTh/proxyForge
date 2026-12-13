import 'dart:typed_data';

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

  /// Octets d'une image de design ([Design.frontPath], [Design.backPath]),
  /// pour l'export d'un deck (FT-121).
  Future<Uint8List> readImage(String path);

  /// Ajoute un design depuis des PNG déjà cadrés et vérifiés (import d'un
  /// deck, FT-121), sans recadrage.
  Future<Design> addPng({
    required String name,
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  });

  /// « Remplacer » à l'import (FT-121) : [design] garde son nom et sa date,
  /// prend la carte et les images données (nouvel id de fichiers, anciens
  /// fichiers supprimés).
  Future<Design> replaceWithPng(
    Design design, {
    required String identity,
    required String cardName,
    required GameId game,
    required Uint8List front,
    required ImageSize size,
    Uint8List? back,
  });

  Future<void> remove(Design design);
}
