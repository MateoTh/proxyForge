import '../models/upscale_job.dart';

/// Processus en cours : on attend sa fin, ou on le tue (annulation).
abstract interface class UpscaleProcess {
  Future<UpscaleOutcome> get done;

  Future<void> kill();
}

/// Port : lancement d'`upscayl-bin`. Ne lève pas : tout échec est un
/// `UpscaleFailed`.
abstract interface class UpscaleRunner {
  Future<UpscaleProcess> start(UpscaleJob job);
}
