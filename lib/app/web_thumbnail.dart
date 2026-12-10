import 'dart:typed_data';

import 'package:flutter/painting.dart';

import '../features/forge/data/web/virtual_files.dart';
import '../features/forge/presentation/widgets/card_tile.dart'
    show ThumbnailImage, thumbnailHosts;

/// Vignettes du web (EN-005 AC-7) : une URL `file:` (Mes designs, dos perso)
/// est lue dans les fichiers virtuels — `MemoryImage` sur l'instance
/// stockée, donc sans redécodage d'un build à l'autre ; le reste vient du
/// réseau (CDN Scryfall).
ThumbnailImage webThumbnail(VirtualFiles files) => (Uri url) {
  if (url.isScheme('file')) {
    final path = url.toFilePath(windows: false);
    try {
      return MemoryImage(files.read(path));
    } on Object {
      return MemoryImage(_transparentPng);
    }
  }
  // FT-118 : un hôte gardé (Yugipedia) se lit dans le cache de la visite.
  return thumbnailHosts[url.host]?.call(url) ?? NetworkImage(url.toString());
};

/// PNG 1×1 transparent : fichier virtuel absent (design supprimé entre-temps).
final Uint8List _transparentPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, //
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, //
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82, //
]);
