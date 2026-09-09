import 'package:equatable/equatable.dart';

/// Résultat de la détection du moteur d'upscale : embarqué (FT-031), Upscayl
/// installé, ou absent.
sealed class UpscaylStatus extends Equatable {
  const UpscaylStatus();
}

/// Détection pas encore terminée.
class UpscaylUnknown extends UpscaylStatus {
  const UpscaylUnknown();

  @override
  List<Object?> get props => const [];
}

class UpscaylMissing extends UpscaylStatus {
  const UpscaylMissing();

  @override
  List<Object?> get props => const [];
}

class UpscaylDetected extends UpscaylStatus {
  const UpscaylDetected({
    required this.path,
    required this.binaryPath,
    required this.modelsDir,
    required this.models,
    this.bundled = false,
  });

  /// Chemin affichable : le paquet / dossier d'installation, ou le binaire
  /// pour un repli `PATH`.
  final String path;

  /// `upscayl-bin` (ou `realesrgan-ncnn-vulkan`) à lancer.
  final String binaryPath;

  /// Dossier passé en `-m`.
  final String modelsDir;

  /// Noms des modèles (`.param` sans extension), triés, listés dynamiquement.
  final List<String> models;

  /// Moteur livré avec l'application (FT-031), par opposition à un Upscayl
  /// installé ou désigné à la main.
  final bool bundled;

  @override
  List<Object?> get props => [path, binaryPath, modelsDir, models, bundled];
}
