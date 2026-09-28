import '../models/card_face.dart';
import '../models/deck_entry.dart';
import '../models/forge_settings.dart';
import '../models/illustration_box.dart';

/// Mélange de l'illustration (FT-063) : l'image upscalée, dont l'illustration
/// est mêlée à l'originale selon [percent]. Rend le chemin de l'image
/// mélangée, reprise du cache ou calculée ; lève si une image est illisible.
abstract interface class IllustrationBlender {
  Future<String> blend({
    required CardKey key,
    required FaceSide side,
    required String rawPath,
    required String upscaledPath,
    required IllustrationBox box,
    required int percent,
    required String engine,
    required String model,
    required Scale scale,
  });
}
