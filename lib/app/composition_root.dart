import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_info.dart';
import '../features/forge/domain/sample_upscaler.dart';
import '../features/forge/data/file_deck_saver.dart';
import '../features/forge/data/file_design_store.dart';
import '../features/forge/data/isolate_deck_codec.dart';
import '../features/forge/data/json_settings_store.dart';
import '../features/forge/data/illustration_blender.dart';
import '../features/forge/data/asset_back_image_store.dart';
import '../features/forge/data/composite_cache_inspector.dart';
import '../features/forge/data/disk_upscale_cache.dart';
import '../features/forge/data/pdf/native_pdf_writer.dart';
import '../features/forge/data/disk_image_cache.dart';
import '../features/forge/data/file_picker_pickers.dart';
import '../features/forge/data/magic/http_gatherer_scans.dart';
import '../features/forge/data/magic/http_scryfall_gateway.dart';
import '../features/forge/data/magic/magic_game.dart';
import '../features/forge/data/magic/scryfall_card_search.dart';
import '../features/forge/data/pokemon/http_tcgdex_gateway.dart';
import '../features/forge/data/pokemon/pokemon_game.dart';
import '../features/forge/data/pokemon/tcgdex_card_search.dart';
import '../features/forge/data/lorcana/lorcana_game.dart';
import '../features/forge/data/lorcana/lorcana_index_store.dart';
import '../features/forge/data/lorcana/lorcanajson_gateway.dart';
import '../features/forge/data/riftbound/riftbound_game.dart';
import 'mpc_wiring.dart';
import 'yugioh_wiring.dart';
import '../features/forge/domain/game/game_catalog.dart';
import '../features/forge/domain/game/game_id.dart';
import '../features/forge/data/io_file_probe.dart';
import '../features/forge/data/io_text_writer.dart';
import '../features/forge/data/process_file_revealer.dart';
import '../features/forge/data/process_upscale_runner.dart';
import '../features/forge/data/temp_workspace.dart';
import '../features/forge/domain/bundled_engine.dart';
import '../features/forge/domain/forge_orchestrator.dart';
import '../features/forge/domain/models/host_os.dart';
import '../features/forge/domain/engine_detector.dart';
import '../features/forge/domain/studio3_writer.dart';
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
  // FT-118 : une image de YGOPRODeck n'est téléchargée qu'une fois ; forge,
  // vignettes et vue grande carte lisent ce magasin.
  final yugioh = wireYugioh(client: client, cacheRoot: cacheRoot.path);
  // FT-138 : arts de MPC Autofill, pour Magic.
  final mpc = wireMpc(
    client: client,
    cacheRoot: cacheRoot.path,
    storeBuild: false,
  );
  final gateway = HttpScryfallGateway(client: client);
  // EN-006 : le jeu forgé. FT-112 : Pokémon est inscrit, l'accueil reste
  // sur Magic jusqu'au sélecteur (FT-114).
  final catalog = GameCatalog({
    GameId.magic: () => magicGame(
      gateway: gateway,
      // FT-082 (POC) : images Gatherer pour toute impression hors anglais.
      scans: HttpGathererScans(client: client),
      mpc: mpc?.support,
      search: ScryfallCardSearch(client: client),
    ),
    GameId.pokemon: () {
      final tcgdex = HttpTcgdexGateway(client: client);
      return pokemonGame(
        gateway: tcgdex,
        search: TcgdexCardSearch(gateway: tcgdex),
      );
    },
    // FT-116 : Lorcana sur LorcanaJSON (index gardé hors du cache d'images)
    // et les images de Ravensburger.
    GameId.lorcana: () => lorcanaGame(
      gateway: LorcanaJsonGateway(
        client: client,
        store: DiskLorcanaIndexStore(
          Directory(p.join(support.path, 'lorcana')),
        ),
      ),
    ),
    // FT-119 : Riftbound, sur le catalogue embarqué ; images du CDN de Riot.
    GameId.riftbound: () =>
        riftboundGame(catalog: () => loadRiftboundCatalog(rootBundle)),
    // FT-118 : Yu-Gi-Oh! sur YGOPRODeck, images gardées dans son magasin.
    GameId.yugioh: yugioh.game,
  });
  // FT-114 : Magic au départ ; le jeu enregistré est repris au lancement.
  final game = catalog.of(GameId.magic);
  final imageCache = DiskImageCache(
    directory: Directory(p.join(cacheRoot.path, 'scryfall')),
    client: client,
    kept: yugioh.store,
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
  return ForgeCubit(
    pipeline: ForgeOrchestrator(
      game: game,
      cache: imageCache,
      workspaces: const TempWorkspaceFactory(),
      runner: ProcessUpscaleRunner(os: _hostOs()),
      pdfWriter: const NativePdfWriter(),
      upscaleCache: upscaleCache,
      textWriter: const IoTextWriter(),
      designs: designs,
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
      inspectors: [imageCache, upscaleCache, yugioh.store, ...?mpc?.inspectors],
    ),
    fileRevealer: ProcessFileRevealer(platform: defaultTargetPlatform),
    decklistPicker: const FilePickerDecklistPicker(),
    pathPicker: const FilePickerPathPicker(),
    game: game,
    games: catalog,
    // FT-030 : dos intégrés copiés dans le cache au premier usage.
    designStore: designs,
    settingsStore: settingsStore,
    // FT-121 : deck complet en ZIP, lu hors du fil de l'interface.
    deckCodec: const IsolateDeckCodec(),
    deckSaver: const FilePickerDeckSaver(),
    appVersion: appVersion,
    // FT-137 L3 : gabarit du fichier de coupe Silhouette (.studio3).
    cutFileTemplate: () async =>
        (await rootBundle.load(studio3TemplateAsset)).buffer.asUint8List(),
    backImageStore: AssetBackImageStore(
      directory: Directory(p.join(cacheRoot.path, 'backs')),
      bundle: rootBundle,
    ),
    // FT-087 : A4, sans recto-verso.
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
