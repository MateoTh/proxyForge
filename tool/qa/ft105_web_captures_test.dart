// Lot 8 (page 7 de la maquette, W1 à W8) : captures de la version web,
// rendues par le moteur Flutter avec les polices embarquées, en 1280 × 800
// (390 × 844 pour W8), sombre et clair. Hors suite : lancé à la main
// (`flutter test tool/qa/ft105_web_captures_test.dart`), il écrit dans
// refs/maquette/qa/ft105/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';

import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft105',
);

const _files = [
  'otj_211', 'otj_195', '2ed_162', 'khm_114', 'war_204', 'c21_336', //
  'cmr_136', 'cmr_319', 'cmr_297', 'cmr_350', 'cmr_41', 'iko_9', //
  'm21_127', 'mh3_275', 'rna_185', 'sta_42', 'war_94', 'avr_86', 'bfz_126',
];

ForgeState _idle(
  CutLayout layout, {
  String? text,
  PaperSize paper = PaperSize.a4,
}) {
  final s = const ForgeState(
    settings: ForgeSettings(outputDir: '', model: ''),
    engine: EngineUnavailable(),
  );
  return s.copyWith(
    settings: s.settings.copyWith(
      print: s.settings.print.copyWith(paper: paper, cutLayout: layout),
    ),
    input: text == null ? null : PastedDecklist(text),
  );
}

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

final _w5 = _idle(CutLayout.guillotine, text: webExampleDecklist).copyWith(
  phase: ForgePhase.running,
  summary: const RunSummary(lineCount: 19, cardCount: 23),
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
    found: 19,
    cacheHits: 0,
    imageCount: 19,
  ),
);

final _w6 = _idle(CutLayout.guillotine, text: webExampleDecklist).copyWith(
  phase: ForgePhase.done,
  summary: const RunSummary(lineCount: 19, cardCount: 23),
  outcome: const ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: 'deck.pdf',
        pageCount: 3,
        bytes: 8000000,
        paper: 'A4',
        duplexPages: 0,
      ),
    ],
  ),
);

final _w7 = _idle(CutLayout.guillotine).copyWith(settingsOpen: true);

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

  final cases = <(String, ForgeState, bool)>[
    ('w1-massicot', _idle(CutLayout.guillotine), false),
    ('w2-presse', _idle(CutLayout.press), false),
    ('w3-silhouette', _idle(CutLayout.silhouette, paper: PaperSize.a3), false),
    (
      'w4-exemple',
      _idle(CutLayout.guillotine, text: webExampleDecklist),
      false,
    ),
    ('w5-en-cours', _w5, false),
    ('w6-termine', _w6, false),
    ('w7-reglages', _w7, false),
    ('w8-telephone', _idle(CutLayout.guillotine), true),
  ];
  for (final b in Brightness.values) {
    for (final (name, state, phone) in cases) {
      testWidgets('$name ${b.name}', (tester) async {
        final size = phone ? const Size(390, 844) : const Size(1280, 800);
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
            theme: forgeTheme(b).copyWith(
              platform: phone ? TargetPlatform.iOS : TargetPlatform.macOS,
            ),
            home: RepaintBoundary(
              key: _key,
              child: BlocProvider<ForgeCubit>.value(
                value: cubit,
                child: phone
                    ? const MobileForgePage(thumbnailImage: _thumb, isWeb: true)
                    : const ForgePage(thumbnailImage: _thumb, isWeb: true),
              ),
            ),
          ),
        );
        await tester.pump();
        await _shoot(tester, '$name-${b.name}');
        await tester.pump(const Duration(seconds: 3));
      });
    }
  }
}
