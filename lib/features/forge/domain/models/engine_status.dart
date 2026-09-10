import 'package:equatable/equatable.dart';

/// État du moteur d'upscale intégré (FT-031/FT-032) : détection en cours,
/// prêt, ou indisponible (moteur absent du bundle — cas dev sans
/// `tool/fetch_engine.sh`, ou build cassé). Plus aucune installation tierce.
sealed class EngineStatus extends Equatable {
  const EngineStatus();
}

/// Détection pas encore terminée.
class EngineDetecting extends EngineStatus {
  const EngineDetecting();

  @override
  List<Object?> get props => const [];
}

/// Moteur introuvable dans le bundle.
class EngineUnavailable extends EngineStatus {
  const EngineUnavailable();

  @override
  List<Object?> get props => const [];
}

/// Moteur prêt : binaire, dossier de modèles, modèles disponibles.
class EngineReady extends EngineStatus {
  const EngineReady({
    required this.binaryPath,
    required this.modelsDir,
    required this.models,
    required this.version,
  });

  /// `upscayl-bin` embarqué à lancer.
  final String binaryPath;

  /// Dossier passé en `-m`.
  final String modelsDir;

  /// Noms des modèles (`.param` sans extension), triés.
  final List<String> models;

  /// Version du binaire (FT-035) : entre dans la clé du cache d'upscale pour
  /// périmer les images produites par un moteur précédent.
  final String version;

  @override
  List<Object?> get props => [binaryPath, modelsDir, models, version];
}
