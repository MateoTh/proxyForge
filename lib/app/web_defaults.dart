import '../features/forge/data/web/virtual_files.dart';
import '../features/forge/domain/models/forge_settings.dart';

/// Réglages initiaux du web (EN-005 AC-6) : ceux du desktop, sortie dans les
/// fichiers virtuels `/out`, sans upscale (le moteur ne tourne pas dans un
/// navigateur).
ForgeSettings webInitialSettings() =>
    const ForgeSettings(outputDir: VirtualFiles.out, skipUpscale: true);

/// Imposé après lecture des réglages enregistrés, quoi qu'ils disent.
ForgeSettings enforceWebSettings(ForgeSettings s) =>
    s.copyWith(outputDir: VirtualFiles.out, skipUpscale: true);
