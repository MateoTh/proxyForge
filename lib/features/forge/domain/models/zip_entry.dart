import 'package:equatable/equatable.dart';

/// Un fichier à placer dans l'archive : nom dans le ZIP ← fichier source.
class ZipEntry extends Equatable {
  const ZipEntry({required this.arcname, required this.sourcePath});

  final String arcname;
  final String sourcePath;

  @override
  List<Object?> get props => [arcname, sourcePath];
}

class ZipResult extends Equatable {
  const ZipResult({
    required this.path,
    required this.fileCount,
    required this.bytes,
  });

  final String path;
  final int fileCount;
  final int bytes;

  @override
  List<Object?> get props => [path, fileCount, bytes];
}
