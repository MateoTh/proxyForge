import '../domain/models/upscale_job.dart';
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
