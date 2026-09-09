import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../domain/models/print_settings.dart';
import '../domain/ports/back_image_store.dart';

/// Copie l'asset d'un dos intégré dans `<directory>/<id>.jpg` au premier
/// appel (`.part` puis renommage) ; un fichier non vide existant est réutilisé
/// sans relire le bundle (FT-030).
class AssetBackImageStore implements BackImageStore {
  const AssetBackImageStore({required this.directory, required this.bundle});

  final Directory directory;
  final AssetBundle bundle;

  @override
  Future<String> materialize(BackPreset preset) async {
    final file = File(p.join(directory.path, preset.fileName));
    if (await file.exists() && await file.length() > 0) return file.path;
    await directory.create(recursive: true);
    final data = await bundle.load(preset.assetPath);
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
    return file.path;
  }
}
