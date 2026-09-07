import 'package:equatable/equatable.dart';

/// Résultat de la détection d'Upscayl. Jamais embarqué : détecté ou absent.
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
  const UpscaylDetected({required this.path, required this.models});

  /// Chemin affichable (app ou binaire).
  final String path;

  /// Noms des modèles (`.param`) listés dynamiquement.
  final List<String> models;

  @override
  List<Object?> get props => [path, models];
}
