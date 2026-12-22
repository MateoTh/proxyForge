import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

/// FT-086 AC-3 : sur le web, le Terminé mobile télécharge les PDF
/// (« Télécharger le PDF » / « Télécharger les PDF ») au lieu de les
/// partager ; le mobile natif garde « Partager… ».
void main() {
  const phone = Size(402, 874);

  const settings = ForgeSettings(
    outputDir: '/out',
    skipUpscale: true,
    print: PrintSettings(paper: PaperSize.a4),
  );

  final grid = PrintPlanner.grid(PaperSize.a4, Bleed.none);
  const front = PrintPage(side: PageSide.front, slots: [], cutMarks: []);
  final plan = PrintPlan(grid: grid, pages: const [front], cardCount: 9);

  PdfOutcome pdf(
    String path, {
    int pages = 1,
    PdfDocumentKind kind = PdfDocumentKind.single,
  }) => PdfOutcome(
    path: path,
    pageCount: pages,
    bytes: pages * 1000,
    paper: 'A4',
    duplexPages: 0,
    plan: pages > 0 ? plan : null,
    kind: kind,
  );

  ForgeState done(List<PdfOutcome> pdfs) => ForgeState(
    settings: settings,
    engine: const EngineUnavailable(),
    cache: sampleCache,
    phase: ForgePhase.done,
    input: const PastedDecklist('1 Sol Ring (C21) 263'),
    summary: const RunSummary(lineCount: 1, cardCount: 9),
    outcome: ForgeOutcome(pdfs: pdfs),
  );

  final one = done([pdf('/out/decklist.pdf', pages: 3)]);
  final two = done([
    pdf(
      '/out/decklist-recto-verso.pdf',
      pages: 2,
      kind: PdfDocumentKind.duplex,
    ),
    pdf('/out/decklist-recto.pdf', pages: 3, kind: PdfDocumentKind.simplex),
  ]);
  final empty = done([pdf('/out/decklist.pdf', pages: 0)]);

  Future<MockForgeCubit> pump(
    WidgetTester tester,
    ForgeState state, {
    required bool isWeb,
  }) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = MockForgeCubit();
    whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
    when(cubit.sharePdf).thenAnswer((_) async {});
    when(cubit.downloadPdfs).thenAnswer((_) async {});
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: MobileForgePage(thumbnailImage: fakeThumbnail, isWeb: isWeb),
        ),
      ),
    );
    await tester.pump();
    return cubit;
  }

  bool isEnabled(WidgetTester tester) {
    final button = tester.widget<ButtonStyleButton>(
      find
          .descendant(
            of: find.byKey(MobileKeys.sharePdfButton),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    );
    return button.enabled;
  }

  Finder inMainButton(Finder f) =>
      find.descendant(of: find.byKey(MobileKeys.sharePdfButton), matching: f);

  group('FT-086 AC-3 — Terminé sur le web', () {
    test('AC-3 - Download labels', () {
      expect(downloadPdfLabel, 'Télécharger le PDF');
      expect(downloadPdfsLabel, 'Télécharger les PDF');
    });

    testWidgets('AC-3 - One PDF reads « Télécharger le PDF »', (tester) async {
      await pump(tester, one, isWeb: true);

      expect(inMainButton(find.text('Télécharger le PDF')), findsOneWidget);
      expect(
        inMainButton(find.byIcon(Icons.file_download_outlined)),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.ios_share_outlined), findsNothing);
      expect(find.text('Partager le PDF'), findsNothing);
      expect(isEnabled(tester), isTrue);
    });

    testWidgets('AC-3 - Two PDFs read « Télécharger les PDF »', (tester) async {
      await pump(tester, two, isWeb: true);

      expect(inMainButton(find.text('Télécharger les PDF')), findsOneWidget);
      expect(find.text('Partager les PDF'), findsNothing);
    });

    testWidgets('AC-3 - The web button downloads, it does not share', (
      tester,
    ) async {
      final cubit = await pump(tester, one, isWeb: true);

      await tester.tap(find.byKey(MobileKeys.sharePdfButton));
      await tester.pump();

      verify(cubit.downloadPdfs).called(1);
      verifyNever(cubit.sharePdf);
    });

    testWidgets('AC-3 - Native mobile keeps « Partager »', (tester) async {
      final cubit = await pump(tester, one, isWeb: false);

      expect(inMainButton(find.text('Partager le PDF')), findsOneWidget);
      expect(
        inMainButton(find.byIcon(Icons.ios_share_outlined)),
        findsOneWidget,
      );
      expect(find.text('Télécharger le PDF'), findsNothing);

      await tester.tap(find.byKey(MobileKeys.sharePdfButton));
      await tester.pump();

      verify(cubit.sharePdf).called(1);
      verifyNever(cubit.downloadPdfs);
    });

    testWidgets('AC-3 - No page, no download', (tester) async {
      final cubit = await pump(tester, empty, isWeb: true);

      expect(isEnabled(tester), isFalse);
      await tester.tap(
        find.byKey(MobileKeys.sharePdfButton),
        warnIfMissed: false,
      );
      await tester.pump();
      verifyNever(cubit.downloadPdfs);
    });
  });

  group('FT-087 AC-3 — interrupteur Recto-verso', () {
    final duplexOff = ForgeState(
      settings: settings.copyWith(
        print: const PrintSettings(paper: PaperSize.a3, duplex: Duplex.off),
      ),
      engine: const EngineUnavailable(),
      cache: sampleCache,
      settingsOpen: true,
      input: const PastedDecklist('1 Sol Ring (C21) 263'),
    );

    // FT-132 (R2) : le recto-verso propose ses trois choix dans le groupe
    // « Recto-verso et dos » ; le bord court du web (FT-087) y figure.
    for (final isWeb in [true, false]) {
      testWidgets('AC-3 - Recto-verso offers the short edge '
          '(isWeb: $isWeb)', (tester) async {
        final cubit = await pump(tester, duplexOff, isWeb: isWeb);

        await tester.tap(
          find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(ForgeKeys.segment(Duplex.shortEdge)));
        await tester.pump();

        verify(() => cubit.setDuplex(Duplex.shortEdge)).called(1);
      });
    }
  });
}
