import '../pipeline/forge_event.dart';
import '../pipeline/forge_request.dart';

/// Port : exécution du pipeline. Le flux se termine après `PdfCompleted` ou
/// `Failed`. Annuler la souscription doit arrêter le travail.
abstract interface class ForgePipeline {
  Stream<ForgeEvent> run(ForgeRequest request);
}
