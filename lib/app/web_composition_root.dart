import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:http/http.dart' as http;

import '../features/forge/data/deck_archive_codec.dart';
import '../features/forge/data/json_settings_store.dart';
import '../features/forge/data/web/browser_deck_saver.dart';
import '../features/forge/data/magic/http_scryfall_gateway.dart';
import '../features/forge/data/magic/magic_game.dart';
import '../features/forge/data/magic/scryfall_card_search.dart';
import '../features/forge/data/pokemon/http_tcgdex_gateway.dart';
import '../features/forge/data/pokemon/pokemon_game.dart';
import '../features/forge/data/pokemon/tcgdex_card_search.dart';
import '../features/forge/data/lorcana/dreamborn_gateway.dart';
import '../features/forge/data/lorcana/lorcana_game.dart';
import '../features/forge/data/riftbound/riftbound_game.dart';
import '../features/forge/data/riftbound/riftbound_images.dart';
import 'yugioh_web_wiring.dart';
import '../features/forge/domain/game/game_catalog.dart';
import '../features/forge/domain/game/game_id.dart';
import '../features/forge/data/scryfall_image_downloader.dart';
import '../features/forge/data/unsupported_upscale.dart';
import '../features/forge/data/web/best_effort_blobs.dart';
import '../features/forge/data/web/browser_bindings.dart';
import '../features/forge/data/web/browser_file_revealer.dart';
import '../features/forge/data/web/clearing_pipeline.dart';
import '../features/forge/data/web/virtual_files.dart';
import '../features/forge/data/web/web_back_image_store.dart';
import '../features/forge/data/web/web_design_store.dart';
import '../features/forge/data/web/web_image_cache.dart';
import '../features/forge/data/web/web_pdf_writer.dart';
import '../features/forge/data/web/web_pickers.dart';
import '../features/forge/data/web/web_settings_store.dart';
import '../features/forge/data/web/web_text_writer.dart';
import '../features/forge/domain/forge_orchestrator.dart';
import '../features/forge/domain/no_engine_locator.dart';
import '../features/forge/domain/sample_upscaler.dart';
import '../features/forge/domain/studio3_writer.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
import 'app_info.dart';
import 'web_defaults.dart';

/// Ce que `main` monte sur le web : le cubit et les fichiers virtuels que
/// lisent les vignettes et le dépôt d'images (EN-005).
class WebRoot {
  const WebRoot({required this.cubit, required this.files});

  final ForgeCubit cubit;
  final VirtualFiles files;
}

/// Câblage web (EN-005 AC-6) : le pipeline desktop sans upscale, sur des
/// fichiers virtuels (`/support/` persisté dans IndexedDB). Scryfall seul :
/// Gatherer refuse les appels d'un navigateur (pas de CORS). Les sorties se
/// téléchargent ; « Ouvrir » ouvre le PDF dans un onglet.
Future<WebRoot> buildWebForgeCubit({
  required BrowserBindings browser,
  http.Client? client,
  AssetBundle? bundle,
}) async {
  // QA EN-005 : persistance au mieux — sans IndexedDB, l'app démarre quand
  // même, le temps de la visite.
  final files = await VirtualFiles.open(BestEffortBlobs(browser.blobs));
  final http.Client net = client ?? http.Client();
  final settingsStore = EnforcedSettingsStore(
    WebSettingsStore(files),
    enforce: enforceWebSettings,
  );
  await _purgePicked(files, settingsStore);

  // FT-118 : Yu-Gi-Oh! par Yugipedia ; ses images sont gardées le temps de
  // la visite et partagées par les vignettes et la forge.
  final yugioh = wireYugiohWeb(client: net, files: files);
  final gateway = HttpScryfallGateway(client: net, sendUserAgent: false);
  // EN-006 : le jeu forgé. FT-082 : pas de Gatherer sur le web. FT-112 :
  // Pokémon est inscrit, l'accueil reste sur Magic jusqu'au sélecteur
  // (FT-114).
  final catalog = GameCatalog({
    GameId.magic: () => magicGame(
      gateway: gateway,
      search: ScryfallCardSearch(client: net, sendUserAgent: false),
    ),
    GameId.pokemon: () {
      final tcgdex = HttpTcgdexGateway(client: net, sendUserAgent: false);
      return pokemonGame(
        gateway: tcgdex,
        search: TcgdexCardSearch(gateway: tcgdex),
      );
    },
    // FT-116 : Lorcana sur dreamborn.ink, données et images (seule source
    // qu'un navigateur peut charger).
    GameId.lorcana: () => lorcanaGame(gateway: DreambornGateway(client: net)),
    // FT-119 : Riftbound, sur le catalogue embarqué ; images DotGG (le CDN de
    // Riot n'a pas d'en-tête CORS).
    GameId.riftbound: () => riftboundGame(
      catalog: () => loadRiftboundCatalog(bundle ?? rootBundle),
      images: RiftboundImages.dotgg,
    ),
    GameId.yugioh: yugioh.game,
  });
  // FT-114 : Magic au départ ; le jeu enregistré est repris au lancement.
  final game = catalog.of(GameId.magic);
  final imageCache = WebImageCache(
    files: files,
    downloader: ScryfallImageDownloader(client: net, sendUserAgent: false),
    kept: yugioh.images,
  );
  const upscaleCache = UnsupportedUpscaleCache();
  final designs = WebDesignStore(files);
  final pdfWriter = WebPdfWriter(files: files);

  final cubit = ForgeCubit(
    pipeline: ClearingPipeline(
      files: files,
      inner: ForgeOrchestrator(
        game: game,
        cache: imageCache,
        workspaces: const UnsupportedWorkspaceFactory(),
        runner: const UnsupportedUpscaleRunner(),
        pdfWriter: pdfWriter,
        upscaleCache: upscaleCache,
        textWriter: WebTextWriter(files: files),
        designs: designs,
      ),
    ),
    pdfWriter: pdfWriter,
    imageCache: imageCache,
    sampleUpscaler: SampleUpscaler(
      cache: upscaleCache,
      runner: const UnsupportedUpscaleRunner(),
      workspaces: const UnsupportedWorkspaceFactory(),
    ),
    engineLocator: const NoEngineLocator(),
    cacheInspector: imageCache,
    fileRevealer: BrowserFileRevealer(files: files, browser: browser.files),
    decklistPicker: const WebDecklistPicker(),
    pathPicker: WebPathPicker(files),
    game: game,
    games: catalog,
    designStore: designs,
    settingsStore: settingsStore,
    // FT-121 : deck complet en ZIP, sur le fil principal (comme les designs).
    deckCodec: const ArchiveDeckCodec(),
    deckSaver: BrowserDeckSaver(browser.files),
    appVersion: appVersion,
    // FT-137 L3 : gabarit du fichier de coupe Silhouette (.studio3).
    cutFileTemplate: () async =>
        (await (bundle ?? rootBundle).load(studio3TemplateAsset)).buffer
            .asUint8List(),
    backImageStore: WebBackImageStore(
      files: files,
      bundle: bundle ?? rootBundle,
    ),
    initialSettings: webInitialSettings(),
  );
  return WebRoot(cubit: cubit, files: files);
}

/// Les images choisies (dos perso, imports de designs) s'accumulent dans
/// `/support/picked/` ; on ne garde que le dos perso des réglages.
Future<void> _purgePicked(
  VirtualFiles files,
  EnforcedSettingsStore store,
) async {
  try {
    final saved = await store.load(initial: webInitialSettings());
    final keep = saved?.print.backImagePath;
    for (final path in files.list(WebPathPicker.directory)) {
      if (path != keep) await files.delete(path);
    }
  } on Object {
    // Ménage seulement : un échec d'IndexedDB n'empêche pas le démarrage.
  }
}
