import '../models/pdf_result.dart';
import '../models/print_plan.dart';

typedef PdfProgressCallback = void Function(int done, int total);

/// Port : écrit le PDF d'un `PrintPlan` (écrase, crée le dossier). Lève une
/// exception (`FileSystemException`, `FormatException`) en cas d'échec ;
/// [onProgress] avance d'une unité par image unique écrite.
abstract interface class PdfWriter {
  Future<PdfResult> write({
    required String pdfPath,
    required PrintPlan plan,
    PdfProgressCallback? onProgress,
  });
}
