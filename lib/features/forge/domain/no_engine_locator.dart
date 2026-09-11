import 'models/engine_status.dart';
import 'ports/engine_locator.dart';

/// Mobile (EN-001) : aucun moteur d'upscale n'est embarqué — le téléphone ne
/// le ferait pas tourner. Répond « indisponible » sans sonder le disque.
class NoEngineLocator implements EngineLocator {
  const NoEngineLocator();

  @override
  Future<EngineStatus> detect() async => const EngineUnavailable();
}
