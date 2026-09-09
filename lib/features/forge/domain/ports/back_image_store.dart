import '../models/print_settings.dart';

/// Port (FT-030) : un dos intégré est un asset ; le pipeline lit des fichiers.
/// `materialize` rend le chemin d'une copie sur disque, créée au premier
/// appel.
abstract interface class BackImageStore {
  Future<String> materialize(BackPreset preset);
}
