import '../features/forge/domain/models/forge_settings.dart';
import '../features/forge/domain/models/print_settings.dart';

/// Réglages initiaux de la racine mobile (EN-001 AC-4) : pas d'upscale (le
/// moteur ne tourne pas sur un téléphone — `UpscaleSkipReason.skippedByUser`,
/// FT-043), PDF seul (pas de ZIP d'images sur mobile), papier A4 (la
/// maquette mobile n'en propose pas d'autre), **recto-verso désactivé**
/// (FT-050, demande utilisateur — le desktop garde son défaut bord long).
/// Le reste aux défauts desktop.
ForgeSettings mobileInitialSettings(String outputDir) => ForgeSettings(
  outputDir: outputDir,
  skipUpscale: true,
  output: OutputKind.pdf,
  print: const PrintSettings(paper: PaperSize.a4, duplex: Duplex.off),
);
