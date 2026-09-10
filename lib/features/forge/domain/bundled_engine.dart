import 'package:equatable/equatable.dart';

import 'models/host_os.dart';

/// Où trouver un moteur d'upscale : binaire + dossier de modèles.
class EngineLocation extends Equatable {
  const EngineLocation({required this.binaryPath, required this.modelsDir});

  final String binaryPath;
  final String modelsDir;

  @override
  List<Object?> get props => [binaryPath, modelsDir];
}

/// Nom du binaire embarqué : `upscayl-bin` (AGPL, helper d'upscale à jour,
/// FT-034). Le binaire Real-ESRGAN MIT 2022 corrompait les images.
const String bundledEngineName = 'upscayl-bin';

/// Version du binaire embarqué (release `upscayl-ncnn` livrée par
/// `tool/fetch_engine.sh`, FT-034). Elle **entre dans la clé du cache
/// d'upscale** (FT-035) : changer de binaire périme les images des versions
/// précédentes, au lieu de reservir un fichier produit par un moteur cassé.
/// Valeur sûre en nom de dossier (ni espace ni séparateur). À incrémenter en
/// même temps que `UP_TAG` du script de récupération.
const String bundledEngineVersion = 'upscayl-bin-20251207-174704';

/// Emplacement du moteur **embarqué** (FT-031), déduit du chemin de
/// l'exécutable de l'application : macOS `<App>.app/Contents/Helpers/…` +
/// `<App>.app/Contents/Resources/engine/models` ; Windows `<dossier de
/// l'exe>\engine\…` ; `null` sur Linux ou hors d'un bundle (`flutter run`
/// depuis un emplacement inattendu) — la détection d'Upscayl prend alors le
/// relais.
EngineLocation? bundledEngine(HostOs os, String executablePath) {
  switch (os) {
    case HostOs.macos:
      const marker = '/Contents/MacOS/';
      final i = executablePath.indexOf(marker);
      if (i < 0) return null;
      final app = executablePath.substring(0, i);
      return EngineLocation(
        binaryPath: '$app/Contents/Helpers/$bundledEngineName',
        modelsDir: '$app/Contents/Resources/engine/models',
      );
    case HostOs.windows:
      final sep = executablePath.contains(r'\') ? r'\' : '/';
      final i = executablePath.lastIndexOf(sep);
      final dir = i < 0 ? '.' : executablePath.substring(0, i);
      return EngineLocation(
        binaryPath: '$dir${sep}engine$sep$bundledEngineName.exe',
        modelsDir: '$dir${sep}engine${sep}models',
      );
    case HostOs.linux:
      return null;
  }
}
