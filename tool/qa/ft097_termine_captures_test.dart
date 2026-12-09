// FT-097 AC-9 : captures de l'écran Terminé desktop (T1, T2 avertissements
// dépliés, T3 decklist copiée), sombre et clair, rendues par le moteur
// Flutter avec les polices embarquées, en 960 × 680 comme la maquette. Hors
// suite : lancé à la main
// (`flutter test tool/qa/ft097_termine_captures_test.dart`), il écrit dans
// refs/maquette/qa/ft097/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(960, 680);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = 'refs/maquette/qa/ft097';

/// Les images de la maquette, dans l'ordre de T1.
const _files = [
  'otj_211', 'otj_195', '2ed_162', '2ed_162', '2ed_162', '2ed_162', //
  'khm_114', 'c21_336', 'c21_336', 'cmm_641', 'cmr_319', 'cmr_297', //
  'cmr_350', 'clb_758', 'cmr_41', 'avr_86', 'bfz_126', 'm21_127', //
  'iko_9', 'war_204', 'rna_185', 'war_94',
];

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

final _t1 =
    const ForgeState(
      settings: ForgeSettings(
        outputDir: '/out',
        model: 'upscayl-standard-4x',
        print: PrintSettings(paper: PaperSize.a4, bleed: Bleed.none),
      ),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.done,
      input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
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

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) => MemoryImage(
  _bytes.putIfAbsent(
    url.pathSegments.last,
    () => File('$_imgDir/${url.pathSegments.last}').readAsBytesSync(),
  ),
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
    for (final name in ['t1', 't2-avertissements', 't3-copiee']) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        final cubit = _MockCubit();
        whenListen(cubit, const Stream<ForgeState>.empty(), initialState: _t1);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.macOS),
            home: RepaintBoundary(
              key: _key,
              child: BlocProvider<ForgeCubit>.value(
                value: cubit,
                child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
              ),
            ),
          ),
        );
        if (name.startsWith('t2')) {
          await tester.tap(find.byKey(ForgeKeys.doneWarningsBar));
        }
        if (name.startsWith('t3')) {
          await tester.tap(find.byKey(ForgeKeys.copyDecklist));
        }
        await tester.pump();
        await _shoot(tester, '$name-${b.name}');
        await tester.pump(const Duration(seconds: 3));
      });
    }
  }
}
