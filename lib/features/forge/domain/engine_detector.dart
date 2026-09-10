import 'bundled_engine.dart';
import 'models/engine_status.dart';
import 'ports/engine_locator.dart';
import 'ports/file_probe.dart';

/// Détection du moteur d'upscale, pure (FT-032) : le binaire et le dossier de
/// modèles **livrés avec l'application** (FT-031). Prêt si les deux existent,
/// indisponible sinon. Remplace `UpscaylResolver` : plus de chemins
/// d'installation, plus de `PATH`, plus d'override.
class EngineDetector implements EngineLocator {
  const EngineDetector({required this.probe, required this.engine});

  final FileProbe probe;

  /// Emplacement du moteur embarqué ; `null` hors bundle (Linux, `flutter run`
  /// depuis un endroit inattendu) → indisponible.
  final EngineLocation? engine;

  @override
  Future<EngineStatus> detect() async {
    final e = engine;
    if (e == null) return const EngineUnavailable();
    if (!await probe.exists(e.binaryPath)) return const EngineUnavailable();
    if (!await probe.exists(e.modelsDir)) return const EngineUnavailable();
    return EngineReady(
      binaryPath: e.binaryPath,
      modelsDir: e.modelsDir,
      models: await _models(e.modelsDir),
      version: bundledEngineVersion,
    );
  }

  Future<List<String>> _models(String dir) async {
    const ext = '.param';
    final names = [
      for (final f in await probe.listFiles(dir))
        if (f.endsWith(ext)) f.substring(0, f.length - ext.length),
    ]..sort();
    return names;
  }
}
