import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';
import 'package:proxyforge/features/forge/presentation/web/web_home_view.dart';
import 'package:proxyforge/features/forge/presentation/web/web_strokes.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/running_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/sheet_view.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/web_home_support.dart';

/// FT-111 : accueil sur grand écran (web large et app desktop).
void main() {
  // FT-120 : vraies métriques ; en police de test, le titre de 84 passe sur
  // six lignes et pousse la mention hors de la page.
  setUpAll(loadBundledFonts);

  Future<ForgeCubit> pump(
    WidgetTester tester,
    Size size, {
    bool isWeb = true,
    ForgeState Function(ForgeState)? state,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = ForgeHarness();
    final cubit = h.build();
    addTearDown(cubit.close);
    await cubit.start();
    cubit.setPaper(PaperSize.a4);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light)
            .copyWith(platform: TargetPlatform.macOS),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: ForgePage(
            isWeb: isWeb,
            thumbnailImage: fakeThumbnail,
            onWindowsDownload: isWeb ? () {} : null,
          ),
        ),
      ),
    );
    if (state != null) cubit.emit(state(cubit.state));
    await tester.pump(Duration.zero);
    return cubit;
  }

  /// Largeur attendue de la planche A4 portrait (massicot).
  double sheetWidth(Size window) {
    final o = WebHomeView.offsetFor(window.width);
    final width = window.width - 2 * o - 720;
    final height = window.height - 64 - 2 * 28 - 27;
    return 210 * math.min(width / 210, height / 297);
  }

  double logoLeft(WidgetTester tester) => tester
      .getTopLeft(
        find.descendant(
          of: find.byType(WebAppBar),
          matching: find.byType(ProxyforgeMark),
        ),
      )
      .dx;

  /// La feuille seule : la colonne compte aussi le slug, plus large en
  /// police de test à 960.
  Size sheetSize(WidgetTester tester) => tester.getSize(
    find.descendant(
      of: find.byKey(ForgeKeys.webSheet),
      matching: find.byType(SheetView),
    ),
  );

  List<Positioned> bars(WidgetTester tester) => tester
      .widgetList<Positioned>(
        find.descendant(
          of: find.byKey(ForgeKeys.webStrokes),
          matching: find.byType(Positioned),
        ),
      )
      .toList();

  test('offsetFor : rien jusqu’à 1600, puis la moitié du surplus', () {
    expect(WebHomeView.offsetFor(1280), 0);
    expect(WebHomeView.offsetFor(1600), 0);
    expect(WebHomeView.offsetFor(1920), 160);
    expect(WebHomeView.offsetFor(2560), 480);
  });

  testWidgets('AC-1 - 1280 × 800 : composition en place, planche 462', (
    tester,
  ) async {
    const size = Size(1280, 800);
    await pump(tester, size);

    expect(tester.getTopLeft(find.byKey(ForgeKeys.webTitle)).dx, 48);
    expect(logoLeft(tester), 48);
    final sheet = tester.getRect(find.byKey(ForgeKeys.webSheet));
    expect(sheet.left, 692);
    expect(sheetSize(tester).width, closeTo(sheetWidth(size), .5));
    expect(sheetSize(tester).width, closeTo(462, 1));
    expect(tester.getRect(find.byKey(ForgeKeys.webStrokes)).left, 660);
    final b = bars(tester);
    expect([for (final p in b) (p.left, p.width)], WebStrokes.wide);
  });

  testWidgets('AC-2 - 1920 × 1080 : décalage 160, planche 660, traits × 1,77', (
    tester,
  ) async {
    const size = Size(1920, 1080);
    await pump(tester, size);

    expect(tester.getTopLeft(find.byKey(ForgeKeys.webTitle)).dx, 208);
    expect(tester.getTopLeft(find.byKey(ForgeKeys.webDropTarget)).dx, 208);
    expect(tester.getTopLeft(find.byKey(ForgeKeys.webMention)).dx, 208);
    expect(logoLeft(tester), 208);
    expect(
      tester.getTopRight(find.byKey(ForgeKeys.webSettings)).dx,
      1920 - 208,
    );
    final sheet = tester.getRect(find.byKey(ForgeKeys.webSheet));
    expect(sheet.left, 852);
    expect(sheetSize(tester).width, closeTo(660, 1));

    final zone = tester.getRect(find.byKey(ForgeKeys.webStrokes));
    expect(zone.left, 820);
    expect(zone.right, 1920);
    const s = 1100 / 620;
    final b = bars(tester);
    for (final (i, (x, w)) in WebStrokes.wide.indexed) {
      expect(b[i].left, closeTo(x * s, .01));
      expect(b[i].width, closeTo(w * s, .01));
      // Assez longue pour couvrir la zone à 24°.
      expect(
        b[i].height,
        greaterThanOrEqualTo(
          (zone.height + 300) / math.cos(24 * math.pi / 180),
        ),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC-3 - 2560 × 1440 : décalage 480, planche 880', (tester) async {
    await pump(tester, const Size(2560, 1440));

    expect(tester.getTopLeft(find.byKey(ForgeKeys.webTitle)).dx, 528);
    final sheet = tester.getRect(find.byKey(ForgeKeys.webSheet));
    expect(sheet.left, 480 + 692);
    expect(sheetSize(tester).width, closeTo(880, 1));
    expect(tester.takeException(), isNull);
  });

  for (final (size, width) in const [
    (Size(960, 680), 240.0),
    (Size(1440, 900), 532.0),
  ]) {
    testWidgets('AC-4 - ${size.width.round()} : planche ${width.round()}', (
      tester,
    ) async {
      await pump(tester, size);
      expect(tester.takeException(), isNull);
      expect(sheetSize(tester).width, closeTo(width, 1));
      // Les traits ne rétrécissent jamais.
      final b = bars(tester);
      expect(b.first.width, greaterThanOrEqualTo(WebStrokes.wide.first.$2));
    });
  }

  for (final (width, left) in const [(1280.0, 80.0), (1920.0, 208.0)]) {
    testWidgets('AC-5 - App macOS ${width.round()} : logo à ${left.round()}', (
      tester,
    ) async {
      await pump(tester, Size(width, 1080), isWeb: false);
      expect(logoLeft(tester), left);
    });
  }

  testWidgets('AC-6 - En cours à 1920 : colonne de 1000 centrée, barre et '
      'traits décalés', (tester) async {
    await pump(
      tester,
      const Size(1920, 1080),
      state: (s) => s.copyWith(
        phase: ForgePhase.running,
        input: const PastedDecklist('1 Sol Ring'),
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        steps: const [
          StepProgress(step: ForgeStep.parse, status: StepStatus.done),
          StepProgress(step: ForgeStep.resolve, status: StepStatus.active),
          StepProgress(step: ForgeStep.download, status: StepStatus.todo),
          StepProgress(step: ForgeStep.upscale, status: StepStatus.todo),
          StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
        ],
      ),
    );
    // FT-128 (MA13) : l'accueil passe à En cours ; l'écran glisse 300 ms.
    await tester.pump(const Duration(milliseconds: 300));

    final run = tester.getRect(find.byType(RunningView));
    expect(run.left, 460);
    expect(run.width, 1000);
    expect(logoLeft(tester), 208);
    expect(tester.getRect(find.byKey(ForgeKeys.webStrokes)).left, 820);
  });
}
