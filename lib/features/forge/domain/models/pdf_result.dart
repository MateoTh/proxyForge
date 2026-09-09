import 'package:equatable/equatable.dart';

class PdfResult extends Equatable {
  const PdfResult({
    required this.path,
    required this.pageCount,
    required this.bytes,
    required this.duplexPages,
  });

  final String path;
  final int pageCount;
  final int bytes;

  /// Pages de la section recto-verso en tête du document (FT-015).
  final int duplexPages;

  @override
  List<Object?> get props => [path, pageCount, bytes, duplexPages];
}
