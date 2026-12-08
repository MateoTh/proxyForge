import 'dart:io';

import '../../domain/models/pdf_result.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/ports/pdf_writer.dart';
import 'jpeg_flattener.dart';
import 'pdf_document.dart';

/// Écrivain PDF maison (FT-011) : le document est assemblé par
/// [writePdfDocument] (EN-005 : cœur partagé avec le web), conversions en
/// isolates ([concurrency] en vol), pages écrites en flux dans `<pdf>.part`
/// puis renommées.
class NativePdfWriter implements PdfWriter {
  const NativePdfWriter({
    this.quality = 92,
    this.concurrency = 4,
    this.flatten = flattenToJpeg,
  });

  final int quality;
  final int concurrency;
  final FlattenFn flatten;

  @override
  Future<PdfResult> write({
    required String pdfPath,
    required PrintPlan plan,
    PdfProgressCallback? onProgress,
  }) async {
    final file = File(pdfPath);
    await file.parent.create(recursive: true);
    final part = File('$pdfPath.part');
    final sink = part.openWrite();
    var closed = false;
    try {
      final pageCount = await writePdfDocument(
        plan: plan,
        add: sink.add,
        flatten: flatten,
        concurrency: concurrency,
        quality: quality,
        onProgress: onProgress,
      );
      await sink.flush();
      await sink.close();
      closed = true;
      if (await file.exists()) await file.delete();
      await part.rename(pdfPath);
      return PdfResult(
        path: pdfPath,
        pageCount: pageCount,
        bytes: await file.length(),
        duplexPages: plan.duplexPageCount,
      );
    } catch (_) {
      if (!closed) await sink.close();
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }
}
