import '../domain/models/card_face.dart';
import '../domain/models/deck_entry.dart';
import '../domain/models/forge_settings.dart';
import '../domain/models/upscale_job.dart';
import '../domain/ports/upscale_cache.dart';
import '../domain/ports/upscale_runner.dart';
import '../domain/ports/workspace.dart';

/// Mobile (EN-001) : l'orchestrateur exige un lanceur et un espace de
/// travail, mais `skipUpscale` est forcé — ces ports ne sont jamais
/// atteints. S'ils le sont, c'est un bug de câblage : on lève plutôt que de
/// simuler un moteur.
class UnsupportedUpscaleRunner implements UpscaleRunner {
  const UnsupportedUpscaleRunner();

  @override
  Future<UpscaleProcess> start(UpscaleJob job) {
    throw UnsupportedError('L’upscale n’est pas disponible sur mobile.');
  }
}

class UnsupportedWorkspaceFactory implements WorkspaceFactory {
  const UnsupportedWorkspaceFactory();

  @override
  Future<Workspace> create() {
    throw UnsupportedError('L’upscale n’est pas disponible sur mobile.');
  }
}

/// Web (EN-005) : pas de cache d'upscale — rien n'est jamais upscalé.
class UnsupportedUpscaleCache implements UpscaleCache {
  const UnsupportedUpscaleCache();

  @override
  Future<String?> lookup(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
  }) async => null;

  @override
  Future<String> store(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
    required String sourcePath,
  }) {
    throw UnsupportedError('L’upscale n’est pas disponible sur le web.');
  }
}
