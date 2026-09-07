import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/ports/file_probe.dart';

/// `FileProbe` sur le disque réel.
class IoFileProbe implements FileProbe {
  const IoFileProbe();

  @override
  Future<bool> exists(String path) async =>
      await FileSystemEntity.type(path) != FileSystemEntityType.notFound;

  @override
  Future<List<String>> listFiles(String dir) async {
    final directory = Directory(dir);
    if (!await directory.exists()) return const [];
    final names = [
      await for (final entity in directory.list(followLinks: false))
        if (entity is File) p.basename(entity.path),
    ]..sort();
    return names;
  }
}
