import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/forge/domain/language_binding.dart';
import '../features/forge/domain/sample_upscaler.dart';
import '../features/forge/data/file_design_store.dart';
import '../features/forge/data/json_settings_store.dart';
import '../features/forge/data/illustration_blender.dart';
import '../features/forge/data/archive_zip_writer.dart';
import '../features/forge/data/asset_back_image_store.dart';
import '../features/forge/data/composite_cache_inspector.dart';
import '../features/forge/data/disk_upscale_cache.dart';
import '../features/forge/data/pdf/native_pdf_writer.dart';
import '../features/forge/data/disk_image_cache.dart';
import '../features/forge/data/file_picker_pickers.dart';
import '../features/forge/data/http_gatherer_scans.dart';
import '../features/forge/data/http_scryfall_gateway.dart';
import '../features/forge/data/io_file_probe.dart';
import '../features/forge/data/io_text_writer.dart';
import '../features/forge/data/process_file_revealer.dart';
import '../features/forge/data/process_upscale_runner.dart';
import '../features/forge/data/temp_workspace.dart';
import '../features/forge/domain/bundled_engine.dart';
import '../features/forge/domain/face_extractor.dart';
import '../features/forge/domain/forge_orchestrator.dart';
import '../features/forge/domain/models/host_os.dart';
import '../features/forge/domain/scryfall_resolver.dart';
import '../features/forge/domain/scryfall_token_resolver.dart';
import '../features/forge/domain/engine_detector.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
import 'desktop_defaults.dart';

/// Câblage des ports : tout est réel (FT-001 … FT-007).
Future<ForgeCubit> buildForgeCubit() async {
  final documents = await getApplicationDocumentsDirectory();
  final cacheRoot = await getApplicationCacheDirectory();
  // FT-077 : Mes designs hors du cache (« Vider le cache » ne les touche pas).
  final support = await getApplicationSupportDirectory();
  final designs = FileDesignStore(Directory(p.join(support.path, 'designs')));
  // EN-004 : réglages retrouvés d'un lancement à l'autre.
  final settingsStore = JsonSettingsStore(
    File(p.join(support.path, 'settings.json')),
  );
  final client = http.Client();
  final gateway = HttpScryfallGateway(client: client);
  final resolver = ScryfallResolver(
    gateway: gateway,
    faces: const FaceExtractor(),
  );
  final imageCache = DiskImageCache(
    directory: Directory(p.join(cacheRoot.path, 'scryfall')),
    client: client,
  );
  // FT-018 : images upscalées persistantes, par modèle et facteur.
  // FT-035 : indexées aussi par version de moteur ; on purge en tâche de fond
  // les images des versions périmées (dont l'ancienne arborescence sans
  // segment de version) au démarrage.
  final upscaleCache = DiskUpscaleCache(
    directory: Directory(p.join(cacheRoot.path, 'upscaled')),
  );
  unawaited(upscaleCache.pruneExcept(bundledEngineVersion));
  // FT-063 : mélanges de l'illustration rangés à côté des upscales (même
  // segment de version : purgés, vidés et comptés avec eux).
  final blender = DiskIllustrationBlender(
    directory: Directory(p.join(cacheRoot.path, 'upscaled')),
  );
  // FT-020/021/022 : jetons créés par les cartes, résolus sur le même gateway,
  // partagé par le pipeline et l'Aperçu.
  final tokenResolver = ScryfallTokenResolver(
    gateway: gateway,
    faces: const FaceExtractor(),
  );
  // FT-079 : impressions localisées, même gateway (débit Scryfall partagé).
  final localizer = LanguageLocalizer(
    gateway: gateway,
    faces: const FaceExtractor(),
    // FT-082 (POC) : images Gatherer pour toute impression hors anglais.
    scans: HttpGathererScans(client: client),
  );
  return ForgeCubit(
    pipeline: ForgeOrchestrator(
      resolver: resolver,
      cache: imageCache,
      workspaces: const TempWorkspaceFactory(),
      runner: ProcessUpscaleRunner(os: _hostOs()),
      zipWriter: const ArchiveZipWriter(),
      pdfWriter: const NativePdfWriter(),
      upscaleCache: upscaleCache,
      textWriter: const IoTextWriter(),
      tokenResolver: tokenResolver,
      designs: designs,
      localizer: localizer,
      blender: blender,
      // FT-069 : un cœur laissé à l'interface, 8 au plus (mémoire).
      blendConcurrency: (Platform.numberOfProcessors - 1).clamp(1, 8),
    ),
    illustrationBlender: blender,
    // FT-057 : la planche de calibrage est écrite hors pipeline.
    pdfWriter: const NativePdfWriter(),
    // FT-060 : image brute de la carte d'exemple (planche couleur).
    imageCache: imageCache,
    // FT-061 : upscales ×2 / ×4 de la carte d'exemple (planche 3 × 3).
    sampleUpscaler: SampleUpscaler(
      cache: upscaleCache,
      runner: ProcessUpscaleRunner(os: _hostOs()),
      workspaces: const TempWorkspaceFactory(),
    ),
    // FT-032 : le moteur d'upscale intégré est la seule source.
    engineLocator: EngineDetector(
      probe: const IoFileProbe(),
      engine: bundledEngine(_hostOs(), Platform.resolvedExecutable),
    ),
    cacheInspector: CompositeCacheInspector(
      path: cacheRoot.path,
      inspectors: [imageCache, upscaleCache],
    ),
    fileRevealer: ProcessFileRevealer(platform: defaultTargetPlatform),
    decklistPicker: const FilePickerDecklistPicker(),
    pathPicker: const FilePickerPathPicker(),
    cardResolver: resolver,
    printingsGateway: gateway,
    tokenResolver: tokenResolver,
    // FT-030 : dos intégrés copiés dans le cache au premier usage.
    designStore: designs,
    settingsStore: settingsStore,
    languageLocalizer: localizer,
    backImageStore: AssetBackImageStore(
      directory: Directory(p.join(cacheRoot.path, 'backs')),
      bundle: rootBundle,
    ),
    // FT-087 : A3, sans recto-verso.
    initialSettings: desktopInitialSettings(
      p.join(documents.path, 'proxyforge'),
    ),
  );
}

HostOs _hostOs() {
  if (Platform.isWindows) return HostOs.windows;
  if (Platform.isMacOS) return HostOs.macos;
  return HostOs.linux;
}
