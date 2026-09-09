import '../models/engine_status.dart';

/// Port : détection du moteur d'upscale **intégré** (FT-032). Plus d'override
/// ni de balayage d'installations tierces.
abstract interface class EngineLocator {
  Future<EngineStatus> detect();
}
