import 'dart:typed_data';

import '../../domain/color_correction.dart';
import '../../domain/models/pdf_result.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/ports/pdf_writer.dart';
import '../pdf/jpeg_flattener.dart';
import '../pdf/pdf_document.dart';
import 'virtual_files.dart';

/// Écrivain PDF du web (EN-005 AC-5) : même cœur que le natif
/// ([writePdfDocument]), une image à la fois sur le fil principal (pas
/// d'isolate dans un navigateur). On rend la main à l'interface avant chaque
/// image : la barre de progression avance, par à-coups (≈ 0,25 s par carte
/// mesurés au spike).
class WebPdfWriter implements PdfWriter {
  const WebPdfWriter({required this.files, this.quality = 92});

  final VirtualFiles files;
  final int quality;

  @override
  Future<PdfResult> write({
    required String pdfPath,
    required PrintPlan plan,
    PdfProgressCallback? onProgress,
  }) async {
    final out = BytesBuilder(copy: false);
    final pageCount = await writePdfDocument(
      plan: plan,
      add: out.add,
      flatten: _flatten,
      concurrency: 1,
      quality: quality,
      onProgress: onProgress,
    );
    final bytes = out.takeBytes();
    await files.write(pdfPath, bytes);
    return PdfResult(
      path: pdfPath,
      pageCount: pageCount,
      bytes: bytes.length,
      duplexPages: plan.duplexPageCount,
    );
  }

  Future<FlatJpeg> _flatten(
    String path,
    double bleed, {
    int quality = 92,
    ColorCorrection color = ColorCorrection.neutral,
  }) async {
    await Future<void>.delayed(Duration.zero);
    return flattenBytes(
      files.read(path),
      bleed,
      quality: quality,
      color: color,
    );
  }
}
