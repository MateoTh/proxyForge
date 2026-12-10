import '../models/border_color.dart';

/// Port : la couleur du fond perdu, lue sur le bord d'une image téléchargée
/// (FT-112, Pokémon : la source ne donne pas la couleur de bordure). `null`
/// si l'image est illisible : la carte garde sa couleur.
abstract interface class EdgeColorSampler {
  Future<BorderColor?> sample(String path);
}
