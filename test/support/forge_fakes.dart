import 'dart:io';
import 'dart:typed_data';

import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/sample_upscaler.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';
import 'package:proxyforge/features/forge/domain/bundled_engine.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/ports/illustration_blender.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/cache_inspector.dart';
import 'package:proxyforge/features/forge/domain/ports/card_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/card_search.dart';
import 'package:proxyforge/features/forge/domain/ports/file_revealer.dart';
import 'package:proxyforge/features/forge/domain/ports/forge_pipeline.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_result.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/ports/pdf_writer.dart';
import 'package:proxyforge/features/forge/domain/ports/pickers.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/back_image_store.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/ports/printings_gateway.dart';
import 'package:proxyforge/features/forge/domain/ports/settings_store.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_localizer.dart';
import 'package:proxyforge/features/forge/domain/ports/sharer.dart';
import 'package:proxyforge/features/forge/domain/ports/token_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/engine_locator.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';

import 'game_fakes.dart';

import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/data/deck_archive_codec.dart';
import 'package:proxyforge/features/forge/domain/ports/deck_transfer.dart';

import 'orchestrator_fakes.dart'
    show
        FakeDesignStore,
        FakeLocalized,
        FakeScanSource,
        FakeRunner,
        FakeUpscaleCache,
        FakeWorkspace,
        FakeWorkspaceFactory;

/// Pipeline scripté à la main : les événements sont poussés par le test,
/// de façon synchrone, pour des assertions déterministes.
class FakePipeline implements ForgePipeline {
  final List<ForgeRequest> requests = [];
  StreamController<ForgeEvent>? _controller;
  bool cancelled = false;

  int get runs => requests.length;

  @override
  Stream<ForgeEvent> run(ForgeRequest request) {
    requests.add(request);
    cancelled = false;
    final controller = StreamController<ForgeEvent>(
      sync: true,
      onCancel: () => cancelled = true,
    );
    _controller = controller;
    return controller.stream;
  }

  void emit(ForgeEvent event) => _controller!.add(event);

  void emitAll(Iterable<ForgeEvent> events) => events.forEach(emit);

  Future<void> close() async => _controller?.close();
}

class MockEngineLocator extends Mock implements EngineLocator {}

class MockCacheInspector extends Mock implements CacheInspector {}

class MockFileRevealer extends Mock implements FileRevealer {}

class MockDecklistPicker extends Mock implements DecklistPicker {}

class MockPathPicker extends Mock implements PathPicker {}

class MockCardResolver extends Mock implements CardResolver {}

class MockPrintingsGateway extends Mock implements PrintingsGateway {}

class MockTokenResolver extends Mock implements TokenResolver {}

class MockBackImageStore extends Mock implements BackImageStore {}

/// EN-001 : port de partage mobile.
class MockSharer extends Mock implements Sharer {}

/// FT-057 : le Cubit écrit lui-même la planche de calibrage.
class MockPdfWriter extends Mock implements PdfWriter {}

/// FT-060 : image brute de la carte d'exemple (planche couleur).
class MockImageCache extends Mock implements ImageCache {}

const readyEngine = EngineReady(
  binaryPath: '/Applications/proxyforge.app/Contents/Helpers/upscayl-bin',
  modelsDir: '/Applications/proxyforge.app/Contents/Resources/engine/models',
  models: ['realesrgan-x4plus', 'realesrgan-x4plus-anime'],
  version: bundledEngineVersion,
);

const initialSettings = ForgeSettings(outputDir: '/out');

const sampleCache = CacheStats(
  path: '~/Library/Caches/proxyforge',
  bytes: 1300000000,
  imageCount: 412,
);

/// EN-004 : réglages persistés en mémoire ; [saved] est rendu par `load`,
/// [writes] reçoit chaque `save`.
class FakeSettingsStore implements SettingsStore {
  ForgeSettings? saved;
  Object? error;
  final List<ForgeSettings> writes = [];

  @override
  Future<ForgeSettings?> load({required ForgeSettings initial}) async => saved;

  @override
  Future<void> save(ForgeSettings settings) async {
    writes.add(settings);
    if (error != null) throw error!;
    saved = settings;
  }
}

/// Cubit prêt à l'emploi : moteur d'upscale prêt, cache connu, pas de
/// decklist. Tous les ports sont accessibles pour `verify`.
class ForgeHarness {
  ForgeHarness({EngineStatus engine = readyEngine}) {
    registerFallbackValue(<DeckEntry>[]);
    registerFallbackValue(<RelatedPart>[]);
    registerFallbackValue(BackPreset.classic);
    registerFallbackValue(GameId.magic);
    when(() => backs.materialize(any(), game: any(named: 'game'))).thenAnswer(
      (i) async =>
          '/cache/backs/${(i.positionalArguments.first as BackPreset).fileNameFor(i.namedArguments[#game] as GameId)}',
    );
    when(() => locator.detect()).thenAnswer((_) async => engine);
    when(
      () => resolver.resolve(any(), onProgress: any(named: 'onProgress')),
    ).thenAnswer((_) async => const ResolveResult(resolved: {}, notFound: []));
    when(
      () =>
          printings.printings(any(), multilingual: any(named: 'multilingual')),
    ).thenAnswer((_) async => const <Printing>[]);
    // FT-080 : langues d'une impression, impressions d'une langue.
    registerFallbackValue(CardLanguage.en);
    when(() => printings.printLanguages(any(), any()))
        .thenAnswer((_) async => const <Printing>[]);
    when(() => printings.printingsIn(any(), any()))
        .thenAnswer((_) async => const <Printing>[]);
    when(
      () => tokens.resolve(
        any(),
        excludeIdentities: any(named: 'excludeIdentities'),
      ),
    ).thenAnswer((_) async => const <ResolvedCard>[]);
    when(() => cache.stats()).thenAnswer((_) async => sampleCache);
    when(() => cache.clear()).thenAnswer((_) async {});
    when(() => revealer.reveal(any())).thenAnswer((_) async {});
    when(() => revealer.open(any())).thenAnswer((_) async {});
    // FT-057 : planche de calibrage écrite par le Cubit.
    registerFallbackValue(
      PrintPlan(
        grid: PrintPlanner.grid(PaperSize.a4, Bleed.none),
        pages: const [],
        cardCount: 0,
      ),
    );
    when(() => sharer.shareFiles(any())).thenAnswer((_) async {});
    when(
      () => pdfWriter.write(
        pdfPath: any(named: 'pdfPath'),
        plan: any(named: 'plan'),
        onProgress: any(named: 'onProgress'),
      ),
    ).thenAnswer(
      (i) async => PdfResult(
        path: i.namedArguments[#pdfPath] as String,
        pageCount: 2,
        bytes: 2048,
        duplexPages: 2,
      ),
    );
  }

  final pipeline = FakePipeline();
  final locator = MockEngineLocator();
  final cache = MockCacheInspector();
  final revealer = MockFileRevealer();
  final decklistPicker = MockDecklistPicker();
  final pathPicker = MockPathPicker();
  final resolver = MockCardResolver();
  final printings = MockPrintingsGateway();
  final tokens = MockTokenResolver();
  final backs = MockBackImageStore();
  final sharer = MockSharer();
  final pdfWriter = MockPdfWriter();
  final images = MockImageCache();

  /// FT-077 : Mes designs en mémoire, vide par défaut.
  final designs = FakeDesignStore();

  /// FT-121 : enregistrement des fichiers exportés.
  final deckSaver = FakeDeckSaver();

  /// EN-004 : rien d'enregistré par défaut.
  final settings = FakeSettingsStore();

  /// FT-079 : impressions localisées scriptées (404 par défaut).
  final localized = FakeLocalized();

  /// FT-082 : images Gatherer scriptées (aucune par défaut).
  final scans = FakeScanSource();

  /// FT-061 : upscale de la carte d'exemple, sur les doublures du pipeline ;
  /// la sortie de `otj-211` existe toujours.
  final upscaleCache = FakeUpscaleCache();
  final runner = FakeRunner();
  final workspace = FakeWorkspace(existing: {'/work/upscaled/otj-211.png'});
  late final sampleUpscaler = SampleUpscaler(
    cache: upscaleCache,
    runner: runner,
    workspaces: FakeWorkspaceFactory(workspace),
  );

  /// [sharer] : `null` par défaut (desktop) ; passer `h.sharer` pour le
  /// câblage mobile (EN-001).
  /// FT-138 : MPC Autofill, absent par défaut ; à poser avant [build].
  MpcSupport? mpc;

  /// FT-140 : recherche de cartes, absente par défaut ; à poser avant
  /// [build].
  CardSearch? search;

  /// Magic sur les doublures du harnais.
  late final Game magic = testGame(
    resolver: resolver,
    printings: printings,
    tokenResolver: tokens,
    localizer: LanguageLocalizer(
      gateway: localized,
      faces: const FaceExtractor(),
      scans: scans,
    ),
    mpc: mpc,
    search: search,
  );

  /// FT-114 : [games] — le catalogue du sélecteur ; `null` : Magic seul.
  ForgeCubit build({
    Sharer? sharer,
    IllustrationBlender? illustrationBlender,
    DateTime Function()? now,
    GameCatalog? games,
  }) => ForgeCubit(
    game: magic,
    games: games,
    now: now ?? DateTime.now,
    sharer: sharer,
    illustrationBlender: illustrationBlender,
    pdfWriter: pdfWriter,
    imageCache: images,
    sampleUpscaler: sampleUpscaler,
    pipeline: pipeline,
    engineLocator: locator,
    cacheInspector: cache,
    fileRevealer: revealer,
    decklistPicker: decklistPicker,
    pathPicker: pathPicker,
    backImageStore: backs,
    designStore: designs,
    settingsStore: settings,
    initialSettings: initialSettings,
    deckCodec: const ArchiveDeckCodec(),
    deckSaver: deckSaver,
    appVersion: '0.1.5',
    cutFileTemplate: cutFileTemplate,
  );

  /// FT-137 L3 : le gabarit SCM embarqué, lu sur le disque.
  Future<Uint8List> Function() cutFileTemplate = () async =>
      File('assets/silhouette/a4-standard-v5.studio3').readAsBytesSync();
}

/// FT-121 : enregistrement simulé ; `/saved/<nom>` ou `null` si [cancel].
class FakeDeckSaver implements DeckFileSaver {
  final List<(String, Uint8List, String)> saved = [];
  bool cancel = false;
  Object? error;

  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (error != null) throw error!;
    if (cancel) return null;
    saved.add((name, bytes, mimeType));
    return '/saved/$name';
  }
}

extension AlsoX<T> on T {
  T also(void Function(T it) block) {
    block(this);
    return this;
  }
}
