/// FT-130 L2 : états du flux (En cours, Terminé, Aperçu, impressions,
/// zoom, filtres, jetons, dos, designs perso, export et import du deck),
/// repris des outils de captures FT-096 à FT-125.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_archive.dart';
import 'package:proxyforge/features/forge/domain/deck_archive/deck_import.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/widgets/deck_conflict_dialog.dart';

import '../support/fixtures.dart';
import '../support/forge_fakes.dart';
import '../support/images.dart';
import 'screen_harness.dart';

const _base = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
  engine: readyEngine,
  cache: sampleCache,
);

/// FT-121 : export et import du deck actifs.
const _baseT = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
  engine: readyEngine,
  cache: sampleCache,
  deckTransfer: true,
);

const _file = FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring');

// --- En cours ---------------------------------------------------------------

List<RunImage> _images(int count, {required int downloaded, int ready = 0}) => [
  for (var i = 0; i < count; i++)
    RunImage(
      name: 'Card ${i + 1}',
      path: i < downloaded ? '/cache/$i.jpg' : null,
      ready: i < ready,
    ),
];

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

final ForgeState runningDownload = _base.copyWith(
  phase: ForgePhase.running,
  input: _file,
  summary: const RunSummary(lineCount: 19, cardCount: 23),
  warnings: const ForgeWarnings(notFound: [NotFoundCard(name: 'Missing')]),
  steps: [
    _step(ForgeStep.parse, StepStatus.done, '19 · 23'),
    _step(ForgeStep.resolve, StepStatus.done),
    _step(ForgeStep.download, StepStatus.active),
    _step(ForgeStep.upscale, StepStatus.todo),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: _images(19, downloaded: 11),
    done: 11,
    total: 19,
    fraction: 11 / 19,
    found: 18,
    cacheHits: 7,
    imageCount: 19,
  ),
);

final ForgeState runningUpscale = runningDownload.copyWith(
  steps: [
    runningDownload.steps[0],
    runningDownload.steps[1],
    _step(ForgeStep.download, StepStatus.done),
    _step(ForgeStep.upscale, StepStatus.active),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: _images(19, downloaded: 19, ready: 6),
    done: 6,
    total: 19,
    fraction: 6 / 19,
    found: 18,
    cacheHits: 7,
    imageCount: 19,
  ),
);

// --- Terminé ----------------------------------------------------------------

PrintPlan _plan() {
  const a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);
  final grid = PrintPlanner.grid(a4.paper, a4.bleed);
  return PrintPlan(
    grid: grid,
    cardCount: 22,
    pages: [
      for (var sheet = 0; sheet < 3; sheet++)
        PrintPage(
          side: PageSide.front,
          cutMarks: const [],
          slots: [
            for (var row = 0; row < grid.rows; row++)
              for (var column = 0; column < grid.columns; column++)
                PrintSlot(
                  column: column,
                  row: row,
                  tile: grid.tile(column, row),
                  card: grid.card(column, row),
                  imagePath: sheet * 9 + row * 3 + column < 22
                      ? '/cache/${sheet * 9 + row * 3 + column}.jpg'
                      : null,
                ),
          ],
        ),
    ],
  );
}

ForgeState _done(ForgeState base) => base.copyWith(
  settings: const ForgeSettings(
    outputDir: '/out',
    model: 'upscayl-standard-4x',
    print: PrintSettings(paper: PaperSize.a4, bleed: Bleed.none),
  ),
  phase: ForgePhase.done,
  input: _file,
  summary: const RunSummary(lineCount: 20, cardCount: 22),
  outcome: ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/out/deck-test.pdf',
        pageCount: 3,
        bytes: 8000000,
        paper: 'A4',
        duplexPages: 0,
        plan: _plan(),
      ),
    ],
  ),
  warnings: const ForgeWarnings(
    unrecognized: [
      UnrecognizedLine(lineNumber: 20, raw: 'SB: 1 Deadly Dispute'),
    ],
    notFound: [
      NotFoundCard(
        name: 'Slaughter Specialist',
        setCode: 'pmid',
        number: '122p',
      ),
    ],
  ),
  changedArtworks: 1,
);

final ForgeState done = _done(_base);
final ForgeState doneT = _done(_baseT);

// --- Aperçu -----------------------------------------------------------------

const _deck = [
  ('Kambal, Profiteering Mayor', 'otj', '211', 1, false),
  ('Lightning Bolt', '2ed', '162', 4, false),
  ('Valki, God of Lies', 'khm', '114', 1, true),
  ("Nadier’s Nightblade", 'cmm', '641', 2, false),
  ('Jeweled Lotus', 'cmr', '319', 1, false),
  ('Arcane Signet', 'cmr', '297', 1, false),
];

final List<Printing> _nadier = [
  for (final c
      in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

List<PreviewCard> _cards() => [
  for (final (name, set, number, qty, dfc) in _deck)
    PreviewCard(
      key: CardKey('$set-$number'),
      originalKey: CardKey(set == 'cmm' ? 'cmr-136' : '$set-$number'),
      name: name,
      set: set,
      number: number,
      qty: qty,
      dfc: dfc,
      thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
      identity: set == 'cmm' ? 'O-nadier' : 'O-$set$number',
    ),
];

ForgeState _preview(
  PreviewState Function(PreviewState) edit, {
  ForgeState base = _base,
}) => base.copyWith(
  phase: ForgePhase.preview,
  input: _file,
  preview: edit(
    PreviewState(
      summary: const RunSummary(lineCount: 20, cardCount: 22),
      cards: _cards(),
    ),
  ),
);

final ForgeState previewGrid = _preview((p) => p);
final ForgeState previewGridT = _preview((p) => p, base: _baseT);

final ForgeState previewPrintings = _preview(
  (p) => p.copyWith(
    open: const CardKey('cmm-641'),
    openCopy: const CopyRef('O-nadier', 1),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
  ),
);

/// FT-139 : le panneau de Valki (deux côtés), exception ou non au réglage.
ForgeState _sides(TwoSidedPrint? sides, {bool open = true}) => _preview(
  (p) => p.copyWith(
    cards: [
      for (final c in p.cards)
        if (!c.dfc)
          c
        else if (sides == null)
          c.withQty(open ? 2 : 1)
        else ...[
          // Q8 : un exemplaire en exception, l'autre au réglage.
          c.withSides(sides).withQty(1),
          if (open) c.withQty(1),
        ],
    ],
    open: open ? PreviewCard.keyFor(const CardKey('khm-114'), sides) : null,
    openCopy: open ? const CopyRef('O-khm114', 0) : null,
    printings: open ? PrintingsLoad.ready : PrintingsLoad.idle,
    catalogs: {'O-khm114': _nadier},
  ),
);

final ForgeState previewSides = _sides(null);
final ForgeState previewSidesException = _sides(TwoSidedPrint.front);
final ForgeState previewSidesGrid = _sides(TwoSidedPrint.back, open: false);

final ForgeState previewZoomPrinting = _preview(
  (p) => p.copyWith(
    open: const CardKey('cmm-641'),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
    zoom: ZoomSession(
      mode: ZoomMode.printings,
      card: const CardKey('cmm-641'),
      variant: CardKey(_nadier.firstWhere((v) => v.set == 'mh3').key.value),
    ),
  ),
);

final ForgeState previewZoomCard = _preview(
  (p) => p.copyWith(
    zoom: const ZoomSession(mode: ZoomMode.cards, card: CardKey('khm-114')),
  ),
);

final ForgeState previewLanguage = _preview(
  (p) => p.copyWith(
    preferredLanguage: CardLanguage.fr,
    open: const CardKey('cmm-641'),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
    printLanguages: {
      const CardKey('cmm-641'): const [
        PrintLanguage(CardLanguage.en, lowRes: false),
      ],
    },
  ),
);

final ForgeState previewFiltersEmpty = _preview(
  (p) => p.copyWith(
    open: const CardKey('cmm-641'),
    openCopy: const CopyRef('O-nadier', 1),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
    filters: const ArtFilters(set: 'mh3', artist: 'Douglas Shuler'),
  ),
);

final ForgeState previewPrintingsFailed = _preview(
  (p) => p.copyWith(
    open: const CardKey('2ed-162'),
    printings: PrintingsLoad.failed,
  ),
);

PreviewToken _token(String key, String name, {int qty = 1, bool on = true}) {
  final parts = key.split('-');
  return PreviewToken(
    card: PreviewCard(
      key: CardKey(key),
      originalKey: CardKey(key),
      name: name,
      set: parts[0],
      number: parts[1],
      qty: qty,
      dfc: false,
      thumbnailUrl: Uri.parse('https://c/tok/${parts[0]}_${parts[1]}.jpg'),
      identity: 'O-$key',
    ),
    kind: CardKind.token,
    enabled: on,
  );
}

final _tokens = [
  _token('tafr-15', 'Treasure', qty: 3),
  _token('tmkc-3', 'Soldier', on: false),
];

final ForgeState previewTokens = _preview(
  (p) => p.copyWith(tokens: _tokens, tokenDuplex: false),
);

final ForgeState previewTokenPair = _preview(
  (p) => p.copyWith(
    tokens: _tokens,
    tokenPins: {const CardKey('tafr-15'): const CardKey('tmkc-3')},
  ),
);

final ForgeState previewBackPicker = _preview(
  (p) => p.copyWith(
    tokens: _tokens,
    tokenPins: {const CardKey('tafr-15'): const CardKey('tmkc-3')},
    backPicker: const CardKey('tafr-15'),
  ),
);

final ForgeState previewTokensLoading = _preview(
  (p) => p.copyWith(tokensLoading: true),
);

Design _design(String id, String name) => Design(
  id: id,
  name: name,
  identity: 'O-2ed162',
  cardName: 'Lightning Bolt',
  createdAt: DateTime(2026, 12, 9),
  frontPath: '/designs/$id.png',
  size: const ImageSize(1200, 900),
);

final _library = DesignLibrary([
  _design('d1', 'Bolt alter'),
  _design('d2', 'Bolt foil-look'),
]);

final ForgeState previewDesigns = _preview(
  (p) => p.copyWith(
    designs: _library,
    cards: [
      for (final c in p.cards)
        c.set == '2ed' ? c.withDesign(_library.designs.first) : c,
    ],
  ),
);

final ForgeState previewDesignsOpen = _preview(
  (p) => p.copyWith(
    designs: _library,
    open: const CardKey('2ed-162'),
    printings: PrintingsLoad.ready,
    catalogs: {'O-2ed162': const []},
  ),
);

final ForgeState previewMissingDesign = _preview(
  (p) => p.copyWith(
    cards: [
      for (final c in p.cards)
        c.set == '2ed'
            ? PreviewCard(
                key: c.key,
                originalKey: c.originalKey,
                name: c.name,
                set: c.set,
                number: c.number,
                qty: c.qty,
                dfc: false,
                thumbnailUrl: c.thumbnailUrl,
                identity: c.identity,
                missingDesign: 'Bolt alter',
              )
            : c,
    ],
  ),
);

final ForgeState previewCrop = _preview(
  (p) => p.copyWith(
    designs: _library,
    open: const CardKey('2ed-162'),
    crop: CropSession(
      sourcePath: '/designs/source.png',
      frame: CropFrame.initial(const ImageSize(1200, 900)),
      cardName: 'Lightning Bolt',
      code: '2ED 162',
      suggestedName: 'Bolt alter',
      applyTo: 4,
    ),
  ),
);

final ForgeState previewUndo = _preview(
  (p) => p.copyWith(
    undo: PreviewUndo(
      kind: PreviewUndoKind.appliedToAll,
      name: 'Lightning Bolt',
      qty: 4,
      code: '2ED 162',
      previousText: '',
      previous: p,
    ),
  ),
);

// --- Import du deck (accueil) ----------------------------------------------

final ForgeState importReading = _baseT.copyWith(
  deckImport: const DeckImportReading('deck-test.zip'),
);

final ForgeState importFailed = _baseT.copyWith(
  deckImport: const DeckImportFailed(
    'deck-test.zip',
    error: DeckArchiveError.notProxyforge,
  ),
);

final DeckImportConflicts conflicts = DeckImportConflicts(
  'deck-test.zip',
  DeckImportPlan(
    game: GameId.magic,
    decklist: '4 Lightning Bolt (2ED) 162 [perso: Bolt alter]',
    items: [
      DesignImportItem(
        incoming: ArchivedDesign(
          name: 'Bolt alter',
          identity: 'O-2ed162',
          cardName: 'Lightning Bolt',
          front: Uint8List(0),
          size: const ImageSize(1200, 900),
        ),
        action: DesignImportAction.conflict,
        existing: _library.designs.first,
      ),
    ],
  ),
  _library,
);

// --- Pages ------------------------------------------------------------------

Widget desktopPage() => const ForgePage(thumbnailImage: fakeThumbnail);
Widget webPage() => ForgePage(
  thumbnailImage: fakeThumbnail,
  isWeb: true,
  onWindowsDownload: () {},
);
Widget phonePage() =>
    MobileForgePage(thumbnailImage: fakeThumbnail, onHome: () {});
Widget narrowPage() =>
    MobileForgePage(thumbnailImage: fakeThumbnail, isWeb: true, onHome: () {});
Widget conflictPage() => Scaffold(
  body: Center(
    child: DeckConflictDialog(
      conflicts: conflicts,
      thumbnailImage: fakeThumbnail,
    ),
  ),
);

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> openExportMenu(WidgetTester tester) =>
    _tap(tester, ForgeKeys.exportMenu);

Future<void> openDesigns(WidgetTester tester) =>
    _tap(tester, ForgeKeys.designsButton);

const desktop = Size(1280, 720);
const web = Size(1280, 800);
const phones = [Size(390, 844), Size(360, 780)];

/// Les scènes de L2.
List<Scene> l2Scenes() => [
  for (final (name, page, size) in [
    ('desktop', desktopPage, desktop),
    ('web', webPage, web),
  ]) ...[
    Scene(
      '$name running, download',
      size: size,
      state: runningDownload,
      page: page,
    ),
    Scene(
      '$name running, upscale',
      size: size,
      state: runningUpscale,
      page: page,
    ),
    Scene('$name done', size: size, state: done, page: page),
    Scene('$name preview', size: size, state: previewGrid, page: page),
    Scene('$name printings', size: size, state: previewPrintings, page: page),
    Scene('$name sides', size: size, state: previewSides, page: page),
    Scene(
      '$name sides exception',
      size: size,
      state: previewSidesException,
      page: page,
    ),
    Scene('$name sides grid', size: size, state: previewSidesGrid, page: page),
    Scene(
      '$name zoom printing',
      size: size,
      state: previewZoomPrinting,
      page: page,
    ),
    Scene('$name zoom card', size: size, state: previewZoomCard, page: page),
    Scene(
      '$name language fallback',
      size: size,
      state: previewLanguage,
      page: page,
    ),
    Scene(
      '$name filters, nothing left',
      size: size,
      state: previewFiltersEmpty,
      page: page,
    ),
    Scene(
      '$name printings failed',
      size: size,
      state: previewPrintingsFailed,
      page: page,
    ),
    Scene('$name tokens', size: size, state: previewTokens, page: page),
    Scene('$name token pair', size: size, state: previewTokenPair, page: page),
    Scene(
      '$name back picker',
      size: size,
      state: previewBackPicker,
      page: page,
    ),
    Scene(
      '$name tokens loading',
      size: size,
      state: previewTokensLoading,
      page: page,
    ),
    Scene(
      '$name custom design applied',
      size: size,
      state: previewDesigns,
      page: page,
    ),
    Scene(
      '$name custom designs in the panel',
      size: size,
      state: previewDesignsOpen,
      page: page,
    ),
    Scene(
      '$name missing design',
      size: size,
      state: previewMissingDesign,
      page: page,
    ),
    Scene('$name crop', size: size, state: previewCrop, page: page),
    Scene('$name undo banner', size: size, state: previewUndo, page: page),
    Scene(
      '$name My designs',
      size: size,
      state: previewDesigns,
      page: page,
      after: openDesigns,
    ),
    Scene(
      '$name export menu',
      size: size,
      state: previewGridT,
      page: page,
      after: openExportMenu,
    ),
    Scene(
      '$name done, export menu',
      size: size,
      state: doneT,
      page: page,
      after: openExportMenu,
    ),
    Scene('$name import reading', size: size, state: importReading, page: page),
    Scene('$name import failed', size: size, state: importFailed, page: page),
  ],
  Scene(
    'deck import conflicts',
    size: desktop,
    state: _base,
    page: conflictPage,
  ),
  for (final size in phones)
    for (final (name, page) in [
      ('phone', phonePage),
      ('narrow web', narrowPage),
    ]) ...[
      Scene(
        '$name running ${size.width.toInt()}',
        size: size,
        state: runningUpscale,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name done ${size.width.toInt()}',
        size: size,
        state: done,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name preview ${size.width.toInt()}',
        size: size,
        state: previewTokens,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name printings ${size.width.toInt()}',
        size: size,
        state: previewPrintings,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name sides ${size.width.toInt()}',
        size: size,
        state: previewSides,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name language fallback ${size.width.toInt()}',
        size: size,
        state: previewLanguage,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name back picker ${size.width.toInt()}',
        size: size,
        state: previewBackPicker,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name crop ${size.width.toInt()}',
        size: size,
        state: previewCrop,
        page: page,
        phonePadding: name == 'phone',
      ),
      Scene(
        '$name zoom card ${size.width.toInt()}',
        size: size,
        state: previewZoomCard,
        page: page,
        phonePadding: name == 'phone',
      ),
    ],
];
