import '../features/forge/data/web/virtual_files.dart';
import 'desktop_defaults.dart';
import '../features/forge/domain/models/forge_settings.dart';

/// Réglages initiaux du web (EN-005 AC-6) : ceux du desktop (A3, sans
/// recto-verso — FT-087), sortie dans les fichiers virtuels `/out`, sans
/// upscale (le moteur ne tourne pas dans un navigateur).
ForgeSettings webInitialSettings() =>
    desktopInitialSettings(VirtualFiles.out).copyWith(skipUpscale: true);

/// Imposé après lecture des réglages enregistrés, quoi qu'ils disent.
ForgeSettings enforceWebSettings(ForgeSettings s) =>
    s.copyWith(outputDir: VirtualFiles.out, skipUpscale: true);
