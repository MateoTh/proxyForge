// FT-107 : le design web sur desktop (macOS), accueil vide, decklist collée,
// Erreur, En cours et Terminé, en 1280 × 800 et 960 × 680, sombre et clair.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft107_desktop_captures_test.dart`), il écrit dans
// refs/maquette/qa/ft107/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => {
    for (final n in names)
      n: Uri.parse('https://cards.scryfall.io/normal/2ed_162.jpg'),
  };
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft107',
);

const _files = [
  'otj_211', 'otj_195', '2ed_162', 'khm_114', 'war_204', 'c21_336', //
  'cmr_136', 'cmr_319', 'cmr_297', 'cmr_350', 'cmr_41', 'iko_9', //
  'm21_127', 'mh3_275', 'rna_185', 'sta_42', 'war_94', 'avr_86', 'bfz_126',
  'otj_211', 'otj_195', '2ed_162',
];

/// Le desktop : moteur prêt, sortie dans un dossier.
ForgeState _web() {
  final s = const ForgeState(
    settings: ForgeSettings(
      outputDir: '/Users/moi/proxies',
      model: 'upscayl-standard-4x',
    ),
    engine: readyEngine,
    cache: CacheStats(path: '', bytes: 14 * 1024 * 1024, imageCount: 19),
  );
  return s.copyWith(
    settings: s.settings.copyWith(
      print: s.settings.print.copyWith(
        paper: PaperSize.a4,
        bleed: Bleed.none,
        duplex: Duplex.longEdge,
      ),
    ),
    input: const PastedDecklist(webExampleDecklist),
  );
}

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

final _w5 = _web().copyWith(
  phase: ForgePhase.running,
  input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
  summary: const RunSummary(lineCount: 19, cardCount: 23),
  warnings: const ForgeWarnings(
    notFound: [NotFoundCard(name: 'Tibalt, Cosmic Impostor')],
  ),
  steps: [
    _step(ForgeStep.parse, StepStatus.done, '19 lignes, 23 cartes'),
    _step(ForgeStep.resolve, StepStatus.done),
    _step(ForgeStep.download, StepStatus.active),
    _step(ForgeStep.upscale, StepStatus.todo),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: [
      for (var i = 0; i < 19; i++)
        RunImage(
          name: 'Carte ${i + 1}',
          path: i < 11 ? '/cache/${_files[i]}.jpg' : null,
        ),
    ],
    done: 11,
    total: 19,
    fraction: 11 / 19,
    found: 18,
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

final _w6 = _web().copyWith(
  phase: ForgePhase.done,
  input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
  summary: const RunSummary(lineCount: 19, cardCount: 22),
  outcome: ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/Users/moi/proxies/deck-test.pdf',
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
      UnrecognizedLine(lineNumber: 19, raw: 'SB: 1 Deadly Dispute'),
    ],
    notFound: [NotFoundCard(name: 'Tibalt, Cosmic Impostor')],
  ),
  changedArtworks: 1,
);

final _vide = _web().copyWith(input: const PastedDecklist(''));

final _collee = _web().copyWith(
  input: const PastedDecklist(
    '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n'
    '1 Valki, God of Lies (KHM) 114\n2 Forest\nSB: 1 Deadly Dispute',
  ),
);

final _sansUpscale = _web().copyWith(
  settings: _web().settings.copyWith(skipUpscale: true),
  input: const PastedDecklist(''),
);

final _erreur = _web().copyWith(
  phase: ForgePhase.failed,
  input: const PastedDecklist(
    '1 Sol Ring (C21) 263\n4 Lightning Bolt (2ED) 162',
  ),
  failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
);

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) => MemoryImage(
  _bytes.putIfAbsent(url.pathSegments.last, () {
    final f = File('$_imgDir/${url.pathSegments.last}');
    return f.existsSync()
        ? f.readAsBytesSync()
        : File('$_imgDir/2ed_162.jpg').readAsBytesSync();
  }),
);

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
    final image = await boundary.toImage(pixelRatio: 1);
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

  final cases = <(String, ForgeState)>[
    ('accueil-vide', _vide),
    ('accueil-collee', _collee),
    ('accueil-sans-upscale', _sansUpscale),
    ('erreur', _erreur),
    ('en-cours', _w5),
    ('termine', _w6),
  ];
  for (final size in const [Size(1280, 800), Size(960, 680)]) {
    for (final b in Brightness.values) {
      for (final (name, state) in cases) {
        final tag = '${size.width.toInt()}';
        testWidgets('$name $tag ${b.name}', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (_) async => null,
          );
          final cubit = _MockCubit();
          whenListen(
            cubit,
            const Stream<ForgeState>.empty(),
            initialState: state,
          );
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: forgeTheme(b).copyWith(platform: TargetPlatform.macOS),
              home: RepaintBoundary(
                key: _key,
                child: BlocProvider<ForgeCubit>.value(
                  value: cubit,
                  child: const ForgePage(thumbnailImage: _thumb),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await _shoot(tester, '$name-$tag-${b.name}');
          expect(tester.takeException(), isNull);
          await tester.pump(const Duration(seconds: 3));
        });
      }
    }
  }
}
