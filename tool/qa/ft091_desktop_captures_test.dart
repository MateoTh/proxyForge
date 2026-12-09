// FT-091 AC-11 : captures desktop (Repos, En cours, Terminé, Aperçu,
// Réglages), clair et sombre, rendues par le moteur Flutter avec les polices
// embarquées et les icônes Material, en 960 × 718. Hors suite : lancé à la
// main (`flutter test tool/qa/ft091_desktop_captures_test.dart`), il écrit
// dans refs/theme-forge/qa/. Plus « En cours » mobile en 375 × 812 (la course
// réelle du simulateur iOS est trop brève pour être capturée).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(960, 680 + BrandBar.height);
const _imgDir = 'refs/theme-forge/maquette/agrandir-img';
const _out = 'refs/theme-forge/qa';

const _idle = ForgeState(
  settings: ForgeSettings(
    outputDir: '/out',
    model: 'upscayl-standard-4x',
    output: OutputKind.both,
  ),
  engine: readyEngine,
  cache: sampleCache,
);

final _pasted = _idle.copyWith(
  input: const PastedDecklist(
    '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263\n1 Kambal (OTJ) 211',
  ),
);

final _running = _pasted.copyWith(
  phase: ForgePhase.running,
  summary: const RunSummary(lineCount: 68, cardCount: 71),
  steps: const [
    StepProgress(
      step: ForgeStep.parse,
      status: StepStatus.done,
      detail: '68 lignes, 71 cartes',
    ),
    StepProgress(
      step: ForgeStep.resolve,
      status: StepStatus.done,
      detail: '64 cartes uniques, lot 1/1',
    ),
    StepProgress(
      step: ForgeStep.download,
      status: StepStatus.active,
      detail: '41 / 64 images (23 depuis le cache)',
      fraction: 41 / 64,
    ),
    StepProgress(step: ForgeStep.upscale, status: StepStatus.todo),
    StepProgress(step: ForgeStep.zip, status: StepStatus.todo),
  ],
);

final _done = _pasted.copyWith(
  phase: ForgePhase.done,
  summary: const RunSummary(lineCount: 68, cardCount: 71),
  outcome: const ForgeOutcome(
    zip: ZipOutcome(
      path: '/out/deck-test.zip',
      fileCount: 71,
      bytes: 412000000,
    ),
    pdfs: [
      PdfOutcome(
        path: '/out/deck-test.pdf',
        pageCount: 8,
        bytes: 52000000,
        paper: 'A3',
        duplexPages: 8,
      ),
    ],
  ),
);

List<PreviewCard> _cards() {
  final files =
      Directory(_imgDir)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.jpg'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final (i, f) in files.take(16).indexed)
      () {
        final name = f.uri.pathSegments.last.replaceAll('.jpg', '');
        final parts = name.split('_');
        return PreviewCard(
          key: CardKey('${parts[0]}-${parts[1]}'),
          originalKey: CardKey('${parts[0]}-${parts[1]}'),
          name: 'Carte ${parts[0].toUpperCase()} ${parts[1]}',
          set: parts[0],
          number: parts[1],
          qty: i % 5 == 0 ? 4 : 1,
          dfc: false,
          thumbnailUrl: Uri.parse('https://c/normal/$name.jpg'),
          oracleId: 'O-$name',
        );
      }(),
  ];
}

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final name = url.pathSegments.last;
  final bytes = _bytes.putIfAbsent(
    name,
    () => File('$_imgDir/$name').existsSync()
        ? File('$_imgDir/$name').readAsBytesSync()
        : File('$_imgDir/2ed_162.jpg').readAsBytesSync(),
  );
  return MemoryImage(bytes);
}

final _key = GlobalKey();

Widget _app(ForgeCubit cubit, Brightness b) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: forgeTheme(Brightness.light),
  darkTheme: forgeTheme(Brightness.dark),
  themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
  themeAnimationDuration: Duration.zero,
  home: RepaintBoundary(
    key: _key,
    child: BlocProvider<ForgeCubit>.value(
      value: cubit,
      child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  double pixelRatio = 2,
}) async {
  await _settle(tester);
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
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

  final preview = _pasted.copyWith(
    phase: ForgePhase.preview,
    preview: PreviewState(
      summary: const RunSummary(lineCount: 68, cardCount: 71),
      cards: _cards(),
    ),
  );

  for (final b in Brightness.values) {
    for (final (name, state) in [
      ('repos', _pasted),
      ('en-cours', _running),
      ('termine', _done),
      ('apercu', preview),
    ]) {
      testWidgets('desktop $name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        await tester.pumpWidget(_app(cubit, b));
        await _shoot(tester, 'desktop-$name-${b.name}');
      });
    }

    testWidgets('mobile en-cours ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(375, 812) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final cubit = _MockCubit();
      whenListen(
        cubit,
        const Stream<ForgeState>.empty(),
        initialState: _running.copyWith(
          steps: [
            for (final s in _running.steps)
              s.step == ForgeStep.upscale
                  ? const StepProgress(
                      step: ForgeStep.upscale,
                      status: StepStatus.skipped,
                    )
                  : s,
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: forgeTheme(Brightness.light),
          darkTheme: forgeTheme(Brightness.dark),
          themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          themeAnimationDuration: Duration.zero,
          home: RepaintBoundary(
            key: _key,
            child: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: const MobileForgePage(),
            ),
          ),
        ),
      );
      await _shoot(tester, 'mobile-en-cours-${b.name}', pixelRatio: 3);
    });

    testWidgets('desktop reglages ${b.name}', (tester) async {
      tester.view.physicalSize = _size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final h = ForgeHarness();
      final cubit = h.build();
      await cubit.start();
      await tester.pumpWidget(_app(cubit, b));
      await tester.pump();
      await tester.tap(find.text('Réglages…'));
      await tester.pumpAndSettle();
      await _shoot(tester, 'desktop-reglages-${b.name}');
      await cubit.close();
    });
  }
}
