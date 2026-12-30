import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/forge/domain/sample_upscaler.dart';
import '../features/forge/data/file_design_store.dart';
import '../features/forge/data/json_settings_store.dart';
import '../features/forge/data/asset_back_image_store.dart';
import '../features/forge/data/composite_cache_inspector.dart';
import '../features/forge/data/disk_image_cache.dart';
import '../features/forge/data/disk_upscale_cache.dart';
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
import '../features/forge/data/io_text_writer.dart';
import '../features/forge/data/mobile_path_picker.dart';
import '../features/forge/data/noop_file_revealer.dart';
import '../features/forge/data/pdf/native_pdf_writer.dart';
import '../features/forge/data/share_plus_sharer.dart';
import '../features/forge/data/unsupported_upscale.dart';
import '../features/forge/domain/forge_orchestrator.dart';
import '../features/forge/domain/no_engine_locator.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
import '../features/token_print/data/asset_token_name_translator.dart';
import '../features/token_print/data/http_art_fetcher.dart';
import '../features/token_print/data/image_ticket_composer.dart';
import '../features/token_print/data/json_token_print_prefs_store.dart';
import '../features/token_print/data/permission_handler_bluetooth_access.dart';
import '../features/token_print/data/reactive_ble_printer_link.dart';
import '../features/token_print/domain/token_search.dart';
import '../features/token_print/presentation/cubit/token_print_cubit.dart';
import 'mobile_defaults.dart';

/// Câblage mobile (EN-001) : même pipeline que desktop, sans upscale.
/// Scryfall, cache disque, PDF maison, decklist imprimée et dos intégrés sont
/// les adaptateurs réels ; le moteur d'upscale est déclaré indisponible et
/// ses ports lèvent s'ils sont atteints (`skipUpscale` forcé). La sortie va
/// dans les Documents de l'app (visibles dans Fichiers sur iOS) ; le PDF et
/// la decklist réécrite se partagent via la feuille système.
Future<ForgeCubit> buildMobileForgeCubit() async {
  final documents = await getApplicationDocumentsDirectory();
  final cacheRoot = await getApplicationCacheDirectory();
  // FT-077 : Mes designs hors du cache (« Vider le cache » ne les touche pas).
  final support = await getApplicationSupportDirectory();
  final designs = FileDesignStore(Directory(p.join(support.path, 'designs')));
  // EN-004 : réglages retrouvés d'un lancement à l'autre.
  // Mobile : pas d'upscale, quoi que dise le fichier (EN-001).
  final settingsStore = EnforcedSettingsStore(
    JsonSettingsStore(File(p.join(support.path, 'settings.json'))),
    enforce: (s) => s.copyWith(skipUpscale: true),
  );
  final client = http.Client();
  // FT-118 : une image de YGOPRODeck n'est téléchargée qu'une fois ; forge,
  // vignettes et vue grande carte lisent ce magasin.
  final yugioh = wireYugioh(client: client, cacheRoot: cacheRoot.path);
  // FT-138 : arts de MPC Autofill, pour Magic ; rien dans une build de store.
  final mpc = wireMpc(
    client: client,
    cacheRoot: cacheRoot.path,
    storeBuild: proxyforgeStoreBuild,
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
    // Jamais dans une build destinée à un store (PROXYFORGE_STORE).
    ...riftboundRegistration(
      storeBuild: proxyforgeStoreBuild,
      build: () =>
          riftboundGame(catalog: () => loadRiftboundCatalog(rootBundle)),
    ),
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
  // Jamais alimenté sur mobile ; présent pour honorer le port et pour que
  // « Vider le cache » couvre le même périmètre que desktop.
  final upscaleCache = DiskUpscaleCache(
    directory: Directory(p.join(cacheRoot.path, 'upscaled')),
  );
  return ForgeCubit(
    pipeline: ForgeOrchestrator(
      game: game,
      cache: imageCache,
      workspaces: const UnsupportedWorkspaceFactory(),
      runner: const UnsupportedUpscaleRunner(),
      pdfWriter: const NativePdfWriter(),
      upscaleCache: upscaleCache,
      textWriter: const IoTextWriter(),
      designs: designs,
    ),
    // FT-057 : la planche de calibrage est écrite hors pipeline.
    pdfWriter: const NativePdfWriter(),
    // FT-060 : image brute de la carte d'exemple (planche couleur).
    imageCache: imageCache,
    // FT-061 : upscales ×2 / ×4 de la carte d'exemple (planche 3 × 3).
    sampleUpscaler: SampleUpscaler(
      cache: upscaleCache,
      runner: const UnsupportedUpscaleRunner(),
      workspaces: const UnsupportedWorkspaceFactory(),
    ),
    engineLocator: const NoEngineLocator(),
    cacheInspector: CompositeCacheInspector(
      path: cacheRoot.path,
      inspectors: [imageCache, upscaleCache, yugioh.store, ...?mpc?.inspectors],
    ),
    fileRevealer: const NoopFileRevealer(),
    decklistPicker: const FilePickerDecklistPicker(),
    pathPicker: const MobilePathPicker(),
    game: game,
    games: catalog,
    designStore: designs,
    settingsStore: settingsStore,
    backImageStore: AssetBackImageStore(
      directory: Directory(p.join(cacheRoot.path, 'backs')),
      bundle: rootBundle,
    ),
    sharer: const SharePlusSharer(),
    initialSettings: mobileInitialSettings(
      p.join(documents.path, 'proxyforge'),
    ),
  );
}

/// Impression thermique de jetons : préférences dans le dossier de support
/// de l'app (FT-070) ; recherche Scryfall, illustrations et composition du
/// ticket en isolate (FT-071).
Future<TokenPrintCubit> buildTokenPrintCubit() async {
  final support = await getApplicationSupportDirectory();
  final client = http.Client();
  final ble = FlutterReactiveBle();
  return TokenPrintCubit(
    prefsStore: JsonTokenPrintPrefsStore(
      File(p.join(support.path, 'token_print.json')),
    ),
    // FT-075 : noms français traduits avant la recherche.
    tokenSearch: TokenSearch(
      HttpScryfallGateway(client: client),
      translator: await loadTokenNameTranslator(rootBundle),
    ),
    fetcher: HttpArtFetcher(client: client),
    composer: const ImageTicketComposer(),
    // FT-072 : une seule instance BLE pour l'accès et le lien.
    access: PermissionHandlerBluetoothAccess(ble: ble),
    link: ReactiveBlePrinterLink(ble: ble),
  );
}
