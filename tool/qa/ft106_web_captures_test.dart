// Lot 8b (page 7 de la maquette, W5 à W7, et l'Aperçu web) : captures de
// la version web, rendues par le moteur Flutter avec les polices embarquées,
// en 1280 × 800, sombre et clair. Hors suite : lancé à la main
// (`flutter test tool/qa/ft106_web_captures_test.dart`), il écrit dans
// refs/maquette/qa/ft106/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft106',
);

const _files = [
  'otj_211', 'otj_195', '2ed_162', 'khm_114', 'war_204', 'c21_336', //
  'cmr_136', 'cmr_319', 'cmr_297', 'cmr_350', 'cmr_41', 'iko_9', //
  'm21_127', 'mh3_275', 'rna_185', 'sta_42', 'war_94', 'avr_86', 'bfz_126',
  'otj_211', 'otj_195', '2ed_162',
];

/// Le navigateur : pas de moteur, cache de la visite.
ForgeState _web() {
  final s = const ForgeState(
    settings: ForgeSettings(outputDir: '', model: ''),
    engine: EngineUnavailable(),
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
  summary: const RunSummary(lineCount: 19, cardCount: 23),
  warnings: const ForgeWarnings(
    notFound: [NotFoundCard(name: 'Tibalt, Cosmic Impostor')],
  ),
  steps: [
    _step(ForgeStep.parse, StepStatus.done, '19 lignes, 23 cartes'),
    _step(ForgeStep.resolve, StepStatus.done),
    _step(ForgeStep.download, StepStatus.active),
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
  summary: const RunSummary(lineCount: 19, cardCount: 22),
  outcome: ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: 'deck-test.pdf',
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

final _w7 = _web().copyWith(settingsOpen: true);

PreviewCard _card(String file, String name, {int qty = 1, bool dfc = false}) {
  final parts = file.split('_');
  return PreviewCard(
    key: CardKey(file),
    originalKey: CardKey(file),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: dfc,
    thumbnailUrl: Uri.parse('https://c/normal/$file.jpg'),
    oracleId: 'O-$file',
    lang: CardLanguage.en,
  );
}

final _apercu = _web().copyWith(
  phase: ForgePhase.preview,
  preview: PreviewState(
    summary: const RunSummary(lineCount: 19, cardCount: 23),
    cards: [
      _card('otj_211', 'Kambal, Profiteering Mayor'),
      _card('2ed_162', 'Lightning Bolt', qty: 4),
      _card('khm_114', 'Valki, God of Lies', dfc: true),
      _card('cmr_136', "Nadier's Nightblade"),
      _card('cmr_319', 'Jeweled Lotus'),
      _card('war_204', 'Tamiyo, Collector of Tales'),
      _card('c21_336', 'Arcane Signet'),
      _card('cmr_297', 'Commander’s Sphere'),
      _card('iko_9', 'Lavabrink Venturer'),
      _card('m21_127', 'Sanguine Indulgence'),
    ],
  ),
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

  final cases = <(String, ForgeState, SettingsTab?)>[
    ('w5-en-cours', _w5, null),
    ('w6-termine', _w6, null),
    ('w7-reglages-deck', _w7, SettingsTab.deck),
    ('w7-reglages-rendu', _w7, SettingsTab.render),
    ('w7-reglages-navigateur', _w7, SettingsTab.installation),
    ('apercu-web', _apercu, null),
  ];
  for (final b in Brightness.values) {
    for (final (name, state, tab) in cases) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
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
        when(cubit.loadRenderSample).thenAnswer((_) async {});
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.macOS),
            home: RepaintBoundary(
              key: _key,
              child: BlocProvider<ForgeCubit>.value(
                value: cubit,
                child: const ForgePage(thumbnailImage: _thumb, isWeb: true),
              ),
            ),
          ),
        );
        await tester.pump();
        if (tab != null && tab != SettingsTab.deck) {
          await tester.tap(find.byKey(ForgeKeys.settingsTab(tab)));
          await tester.pump();
        }
        await _shoot(tester, '$name-${b.name}');
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 3));
      });
    }
  }
}
