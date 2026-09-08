import 'package:equatable/equatable.dart';

class PdfResult extends Equatable {
  const PdfResult({
    required this.path,
    required this.pageCount,
    required this.bytes,
  });

  final String path;
  final int pageCount;
  final int bytes;

  @override
  List<Object?> get props => [path, pageCount, bytes];
}
