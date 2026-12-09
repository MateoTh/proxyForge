// FT-096 AC-9 : captures de l'écran En cours desktop (E3 téléchargement, E4
// upscale, et un deck de 100 images), sombre et clair, rendues par le moteur
// Flutter avec les polices embarquées, en 960 × 680 comme la maquette. Hors
// suite : lancé à la main
// (`flutter test tool/qa/ft096_en_cours_captures_test.dart`), il écrit dans
// refs/maquette/qa/ft096/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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
const _out = 'refs/maquette/qa/ft096';

/// Les 19 images de la maquette, dans son ordre.
const _files = [
  'otj_211', 'otj_195', '2ed_162', 'khm_114', 'war_204', 'c21_336', //
  'cmr_136', 'cmr_319', 'cmr_297', 'cmr_350', 'cmr_41', 'iko_9', //
  'm21_127', 'mh3_275', 'rna_185', 'sta_42', 'war_94', 'avr_86', 'bfz_126',
];

List<RunImage> _images(int count, {required int downloaded, int ready = 0}) => [
  for (var i = 0; i < count; i++)
    RunImage(
      name: i == 11 ? 'Tibalt, Cosmic Impostor' : 'Carte ${i + 1}',
      path: i < downloaded ? '/cache/${_files[i % _files.length]}.jpg' : null,
      ready: i < ready,
    ),
];

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

final _e3 =
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.running,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      summary: const RunSummary(lineCount: 19, cardCount: 23),
      warnings: const ForgeWarnings(
        notFound: [NotFoundCard(name: 'Carte absente')],
      ),
      steps: [
        _step(ForgeStep.parse, StepStatus.done, '19 lignes, 23 cartes'),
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

final _e4 = _e3.copyWith(
  steps: [
    _e3.steps[0],
    _e3.steps[1],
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

final _hundred = _e3.copyWith(
  summary: const RunSummary(lineCount: 100, cardCount: 100),
  warnings: const ForgeWarnings(),
  run: RunProgress(
    images: _images(100, downloaded: 40),
    done: 40,
    total: 100,
    fraction: .4,
    found: 100,
    cacheHits: 12,
    imageCount: 100,
  ),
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
    await tester.pump(const Duration(milliseconds: 400));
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
    for (final (name, state) in [
      ('e3-telechargement', _e3),
      ('e4-upscale', _e4),
      ('cent-images', _hundred),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b),
            home: RepaintBoundary(
              key: _key,
              child: BlocProvider<ForgeCubit>.value(
                value: cubit,
                child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
              ),
            ),
          ),
        );
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
