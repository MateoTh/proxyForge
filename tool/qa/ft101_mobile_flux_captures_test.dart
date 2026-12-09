// FT-101 (lot 7a) : captures du flux mobile (MB1 à MB4), sombre et clair, rendues par
// le moteur Flutter avec les polices embarquées, en 390 × 844 comme la
// maquette (barre d'état 47, barre d'accueil 34). Hors suite : lancé à la
// main (`flutter test tool/qa/ft101_mobile_flux_captures_test.dart
// [--dart-define=OUT=…]`), il écrit dans refs/maquette/qa/ft101/ (ou
// dans OUT).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/mobile_shell_page.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/token_print_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(390, 844);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft101',
);

const _decklist = '''1 Kambal, Profiteering Mayor (OTJ) 211
1 Baron Bertram Graywater (OTJ) 195
4 Lightning Bolt (2ED) 162
1 Valki, God of Lies (KHM) 114
2 Adrix and Nev, Twincasters (C21) 336
1 Nadier’s Nightblade (CMR) 136
1 Jeweled Lotus (CMR) 319
1 Arcane Signet (CMR) 297
1 Command Tower (CMR) 350
1 Hunted Horror (CLB) 758
1 Raise the Alarm (CMR) 41
1 Blood Artist (AVR) 86
1 Zulaport Cutthroat (BFZ) 126
1 Vito, Thorn of the Dusk Rose (M21) 127
1 Divine Arrow (IKO) 9
1 Mayhem Devil (WAR) 204
1 Judith, the Scourge Diva (RNA) 185
1 Kaya’s Ghostform (WAR) 94
SB: 1 Deadly Dispute''';

const _files = [
  'otj_211', 'otj_195', '2ed_162', '2ed_162', '2ed_162', '2ed_162', //
  'khm_114', 'c21_336', 'c21_336', 'cmm_641', 'cmr_319', 'cmr_297', //
  'cmr_350', 'clb_758', 'cmr_41', 'avr_86', 'bfz_126', 'm21_127', //
  'iko_9', 'war_204', 'rna_185', 'war_94',
];

const _base = ForgeState(
  settings: ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
    print: PrintSettings(
      paper: PaperSize.a4,
      backPreset: BackPreset.classic,
      backImagePath: '/cache/backs/classic.jpg',
    ),
  ),
  engine: EngineUnavailable(),
  cache: sampleCache,
);

final _mb2 = _base.copyWith(
  input: const PastedDecklist(_decklist),
  summary: const RunSummary(lineCount: 20, cardCount: 23),
);

List<RunImage> _images(int count, int downloaded) => [
  for (var i = 0; i < count; i++)
    RunImage(
      name: 'Carte ${i + 1}',
      path: i < downloaded ? '/cache/${_files[i % _files.length]}.jpg' : null,
    ),
];

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

final _mb3 = _mb2.copyWith(
  phase: ForgePhase.running,
  input: const FileDecklist(name: 'deck-test.txt', text: _decklist),
  steps: [
    _step(ForgeStep.parse, StepStatus.done, '19 lignes, 23 cartes'),
    _step(ForgeStep.resolve, StepStatus.done),
    _step(ForgeStep.download, StepStatus.active),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: _images(19, 11),
    done: 11,
    total: 19,
    fraction: 11 / 19,
    found: 18,
    cacheHits: 7,
    imageCount: 19,
  ),
);

PrintPlan _plan() {
  const a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);
  final grid = PrintPlanner.grid(a4.paper, a4.bleed);
  return PrintPlan(
    grid: grid,
    cardCount: _files.length,
    pages: [
      for (var sheet = 0; sheet < 3; sheet++)
        PrintPage(
          side: PageSide.front,
          cutMarks: const [],
          slots: [
            for (var row = 0; row < grid.rows; row++)
              for (var column = 0; column < grid.columns; column++)
                () {
                  final i = sheet * 9 + row * 3 + column;
                  return PrintSlot(
                    column: column,
                    row: row,
                    tile: grid.tile(column, row),
                    card: grid.card(column, row),
                    imagePath: i < _files.length
                        ? '/cache/${_files[i]}.jpg'
                        : null,
                    bleedColor: BorderColor.black,
                  );
                }(),
          ],
        ),
    ],
  );
}

final _mb4 = _mb2.copyWith(
  phase: ForgePhase.done,
  input: const FileDecklist(name: 'deck-test.txt', text: _decklist),
  summary: const RunSummary(lineCount: 20, cardCount: 22),
  outcome: ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/docs/proxyforge/deck-test.pdf',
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

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final last = url.pathSegments.last;
  final file = File('$_imgDir/$last').existsSync() ? last : '2ed_162.jpg';
  return MemoryImage(
    _bytes.putIfAbsent(file, () => File('$_imgDir/$file').readAsBytesSync()),
  );
}

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await loadBundledFonts();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
    Directory(_out).createSync(recursive: true);
  });

  for (final b in Brightness.values) {
    for (final (name, state, deck) in [
      ('mb1-accueil', _base, false),
      ('mb2-decklist', _mb2, true),
      ('mb3-en-cours', _mb3, true),
      ('mb4-termine', _mb4, true),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
        tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
        addTearDown(tester.view.reset);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        final tokens = TokenPrintHarness(
          prefs: const TokenPrintPrefs(
            printer: SavedPrinter(id: 'a', name: 'GB03'),
          ),
        ).build();
        await tokens.start();
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.iOS),
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<ForgeCubit>.value(value: cubit),
                BlocProvider<TokenPrintCubit>.value(value: tokens),
              ],
              child: const MobileShellPage(thumbnailImage: _thumb),
            ),
          ),
        );
        await tester.pump();
        if (deck) {
          await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
