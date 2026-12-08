import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:http/http.dart' as http;

import '../features/forge/data/json_settings_store.dart';
import '../features/forge/data/http_scryfall_gateway.dart';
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
import '../features/forge/data/web/web_zip_writer.dart';
import '../features/forge/domain/face_extractor.dart';
import '../features/forge/domain/forge_orchestrator.dart';
import '../features/forge/domain/language_binding.dart';
import '../features/forge/domain/no_engine_locator.dart';
import '../features/forge/domain/sample_upscaler.dart';
import '../features/forge/domain/scryfall_resolver.dart';
import '../features/forge/domain/scryfall_token_resolver.dart';
import '../features/forge/presentation/cubit/forge_cubit.dart';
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

  final gateway = HttpScryfallGateway(client: net, sendUserAgent: false);
  const faces = FaceExtractor();
  final resolver = ScryfallResolver(gateway: gateway, faces: faces);
  final imageCache = WebImageCache(
    files: files,
    downloader: ScryfallImageDownloader(client: net, sendUserAgent: false),
  );
  const upscaleCache = UnsupportedUpscaleCache();
  final tokenResolver = ScryfallTokenResolver(gateway: gateway, faces: faces);
  // FT-079 : impressions localisées ; FT-082 : pas de Gatherer sur le web.
  final localizer = LanguageLocalizer(gateway: gateway, faces: faces);
  final designs = WebDesignStore(files);
  final pdfWriter = WebPdfWriter(files: files);

  final cubit = ForgeCubit(
    pipeline: ClearingPipeline(
      files: files,
      inner: ForgeOrchestrator(
        resolver: resolver,
        cache: imageCache,
        workspaces: const UnsupportedWorkspaceFactory(),
        runner: const UnsupportedUpscaleRunner(),
        zipWriter: WebZipWriter(files: files),
        pdfWriter: pdfWriter,
        upscaleCache: upscaleCache,
        textWriter: WebTextWriter(files: files),
        tokenResolver: tokenResolver,
        designs: designs,
        localizer: localizer,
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
    cardResolver: resolver,
    printingsGateway: gateway,
    tokenResolver: tokenResolver,
    designStore: designs,
    settingsStore: settingsStore,
    languageLocalizer: localizer,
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
