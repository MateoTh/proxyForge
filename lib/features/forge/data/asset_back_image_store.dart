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
    // Correction du 2026-09-10 : la copie faite au premier usage survivait
    // aux mises à jour de l'asset (le PDF gardait l'ancien dos rogné). Une
    // copie n'est réutilisée que si elle a la taille de l'asset courant.
    final data = await bundle.load(preset.assetPath);
    if (await file.exists() && await file.length() == data.lengthInBytes) {
      return file.path;
    }
    await directory.create(recursive: true);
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
