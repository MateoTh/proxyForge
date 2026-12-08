import '../../domain/pipeline/forge_event.dart';
import '../../domain/pipeline/forge_request.dart';
import '../../domain/ports/forge_pipeline.dart';
import 'virtual_files.dart';

/// Web (EN-005 AC-6) : vide `/out/` au début de chaque run — les sorties
/// vivent en mémoire, elles ne s'accumulent pas d'un deck à l'autre.
class ClearingPipeline implements ForgePipeline {
  const ClearingPipeline({required this.inner, required this.files});

  final ForgePipeline inner;
  final VirtualFiles files;

  @override
  Stream<ForgeEvent> run(ForgeRequest request) async* {
    await files.deleteUnder(VirtualFiles.out);
    yield* inner.run(request);
  }
}
