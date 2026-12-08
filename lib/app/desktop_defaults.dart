import '../features/forge/domain/models/forge_settings.dart';
import '../features/forge/domain/models/print_settings.dart';

/// Réglages initiaux du desktop (FT-087) : A4, **sans recto-verso** — un seul
/// PDF par défaut. Le reste aux défauts du domaine. Le web en part aussi
/// (`webInitialSettings`) ; le mobile natif a les siens (EN-001, FT-050).
ForgeSettings desktopInitialSettings(String outputDir) => ForgeSettings(
  outputDir: outputDir,
  print: const PrintSettings(paper: PaperSize.a4, duplex: Duplex.off),
);
