import 'image_cache_naming.dart';
import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'models/engine_status.dart';
import 'models/forge_settings.dart';
import 'models/upscale_job.dart';
import 'ports/upscale_cache.dart';
import 'ports/upscale_runner.dart';
import 'ports/workspace.dart';

/// Upscale d'**une** image à la demande (FT-061, planche couleur) : la
/// séquence de `ForgeOrchestrator._upscale` (FT-014, FT-018, FT-035) pour une
/// seule face — cache d'abord, sinon espace de travail, moteur, puis dépôt
/// dans le cache, que la forge suivante reprendra.
class SampleUpscaler {
  const SampleUpscaler({
    required this.cache,
    required this.runner,
    required this.workspaces,
  });

  final UpscaleCache cache;
  final UpscaleRunner runner;
  final WorkspaceFactory workspaces;

  /// Chemin de l'image upscalée au facteur [scale], ou `null` si le moteur
  /// échoue ou ne produit rien. L'espace de travail est toujours libéré.
  Future<String?> upscale({
    required CardKey key,
    required FaceSide side,
    required String rawPath,
    required EngineReady engine,
    required String model,
    required Scale scale,
  }) async {
    final hit = await cache.lookup(
      key,
      side,
      engine: engine.version,
      model: model,
      scale: scale,
    );
    if (hit != null) return hit;
    final ws = await workspaces.create();
    try {
      final name = cacheFileName(key, side);
      await ws.copyIn(rawPath, name);
      final process = await runner.start(
        UpscaleJob(
          binaryPath: engine.binaryPath,
          modelsDir: engine.modelsDir,
          model: model,
          scale: scale,
          inputDir: ws.rawDir,
          outputDir: ws.upscaledDir,
        ),
      );
      final outcome = await process.done;
      if (outcome is! UpscaleSucceeded) return null;
      final out = ws.upscaledPath(name);
      if (!await ws.exists(out)) return null;
      return await cache.store(
        key,
        side,
        engine: engine.version,
        model: model,
        scale: scale,
        sourcePath: out,
      );
    } finally {
      await ws.dispose();
    }
  }
}
