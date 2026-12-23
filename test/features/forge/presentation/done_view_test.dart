import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/bleed_image.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-097 : écran Terminé desktop (`refs/maquette/forge-2-desktop-flux`,
/// `#termine`, T1, T2, T3).

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);

/// Un plan A4 de [cards] cartes sur des pages de 9, recto seul, ou recto
/// puis verso par feuille ([duplex]).
PrintPlan _plan(int cards, {bool duplex = false, Bleed bleed = Bleed.none}) {
  final grid = PrintPlanner.grid(_a4.paper, bleed);
  final sheets = (cards / grid.perPage).ceil();
  PrintPage page(int sheet, PageSide side) => PrintPage(
    side: side,
    cutMarks: const [],
    slots: [
      for (var row = 0; row < grid.rows; row++)
        for (var column = 0; column < grid.columns; column++)
          () {
            final i = sheet * grid.perPage + row * grid.columns + column;
            return PrintSlot(
              column: column,
              row: row,
              tile: grid.tile(column, row),
              card: grid.card(column, row),
              imagePath: i < cards
                  ? '/cache/${side == PageSide.back ? 'back' : i}.png'
                  : null,
            );
          }(),
    ],
  );
  return PrintPlan(
    grid: grid,
    cardCount: cards,
    duplexPageCount: duplex ? sheets * 2 : 0,
    pages: [
      for (var s = 0; s < sheets; s++) ...[
        page(s, PageSide.front),
        if (duplex) page(s, PageSide.back),
      ],
    ],
  );
}

PdfOutcome _pdf(
  String name,
  PrintPlan plan, {
  int bytes = 8000000,
  PdfDocumentKind kind = PdfDocumentKind.single,
}) => PdfOutcome(
  path: '/out/$name',
  pageCount: plan.pages.length,
  bytes: bytes,
  paper: 'A4',
  duplexPages: plan.duplexPageCount,
  kind: kind,
  plan: plan,
);

const _warnings = ForgeWarnings(
  unrecognized: [UnrecognizedLine(lineNumber: 20, raw: 'SB: 1 Deadly Dispute')],
  notFound: [
    NotFoundCard(name: 'Slaughter Specialist', setCode: 'pmid', number: '122p'),
  ],
);

/// T1 : 22 cartes en 3 planches A4, un artwork changé, deux avertissements.
final _t1 =
    const ForgeState(
      settings: ForgeSettings(
        outputDir: '/out',
        model: 'upscayl-standard-4x',
        print: _a4,
      ),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.done,
      input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
      summary: const RunSummary(lineCount: 20, cardCount: 22),
      outcome: ForgeOutcome(pdfs: [_pdf('deck-test.pdf', _plan(22))]),
      warnings: _warnings,
      changedArtworks: 1,
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(960, 680),
  bool isWeb = false,
  TargetPlatform platform = TargetPlatform.macOS,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(cubit.reveal).thenAnswer((_) async {});
  when(() => cubit.openPdfAt(any())).thenAnswer((_) async {});
  when(cubit.openPdf).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark).copyWith(platform: platform),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call, isWeb: isWeb),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

void main() {
  setUpAll(loadBundledFonts);

  group('FT-097 — textes (fonctions pures)', () {
    test('AC-1 - Planches et ligne fichier', () {
      expect(sheetsLabel(1), '1 planche');
      expect(sheetsLabel(3), '3 planches');
      expect(doneFileDetail(cards: 22, bytes: 8000000), ' · 22 cartes · 8 Mo');
      expect(doneFileDetail(cards: 1, bytes: 2000000), ' · 1 carte · 2 Mo');
    });

    test('AC-2 - Phrase des artworks changés', () {
      expect(changedArtworksLabel(0), isNull);
      expect(
        changedArtworksLabel(1),
        '1 artwork changé : la decklist a été mise à jour.',
      );
      expect(
        changedArtworksLabel(3),
        '3 artworks changés : la decklist a été mise à jour.',
      );
    });

    test('AC-4 - Légendes des planches', () {
      expect(doneSheetCaption(1, PdfDocumentKind.single), 'p. 1');
      expect(doneSheetCaption(3, PdfDocumentKind.duplex), 'recto-verso · p. 3');
      expect(doneSheetCaption(1, PdfDocumentKind.simplex), 'recto · p. 1');
    });

    test('AC-4 - Une planche par feuille : les pages recto', () {
      final sheets = doneSheets(
        ForgeOutcome(pdfs: [_pdf('a.pdf', _plan(22, duplex: true))]),
      );
      expect(sheets.map((s) => s.pageNumber), [1, 3, 5]);
      expect(sheets.map((s) => s.pdfIndex), [0, 0, 0]);
    });

    test('AC-4 - Deux PDF : les planches du premier puis du second', () {
      final sheets = doneSheets(
        ForgeOutcome(
          pdfs: [
            _pdf(
              'a-recto-verso.pdf',
              _plan(18, duplex: true),
              kind: PdfDocumentKind.duplex,
            ),
            _pdf('a-recto.pdf', _plan(4), kind: PdfDocumentKind.simplex),
          ],
        ),
      );
      expect(sheets.map((s) => (s.pdfIndex, s.pageNumber)), [
        (0, 1),
        (0, 3),
        (1, 1),
      ]);
    });

    test('AC-5 - Résumé : « carte(s) introuvable(s) »', () {
      expect(
        warningsSummary(unrecognized: 1, notFound: 1),
        '1 ligne non reconnue, 1 carte introuvable',
      );
      expect(
        warningsSummary(unrecognized: 0, notFound: 2),
        '2 cartes introuvables',
      );
    });
  });

  group('FT-097 — écran (960 × 680)', () {
    testWidgets('AC-1 - En-tête : statut, héros, fichier, deux boutons de 40', (
      tester,
    ) async {
      final cubit = await _pump(tester, _t1);

      expect(find.text('Terminé'), findsOneWidget);
      expect(find.text('3 planches'), findsOneWidget);
      expect(find.text('deck-test.pdf'), findsOneWidget);
      expect(find.text(' · 22 cartes · 8 Mo'), findsOneWidget);
      expect(find.text('Révéler dans le Finder'), findsOneWidget);
      expect(tester.getSize(find.byKey(ForgeKeys.revealAll)).height, 40);
      expect(tester.getSize(find.byKey(ForgeKeys.newDecklist)).height, 40);
      await tester.tap(find.byKey(ForgeKeys.revealAll));
      verify(cubit.reveal).called(1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-1 - Windows : « Révéler dans l’Explorateur »', (
      tester,
    ) async {
      await _pump(tester, _t1, platform: TargetPlatform.windows);
      expect(find.text('Révéler dans l’Explorateur'), findsOneWidget);
    });

    testWidgets('AC-2 - Phrase et bouton ; sans changement, le bouton seul', (
      tester,
    ) async {
      await _pump(tester, _t1);
      expect(
        find.text('1 artwork changé : la decklist a été mise à jour.'),
        findsOneWidget,
      );
      expect(find.text('Copier la decklist'), findsOneWidget);
      expect(tester.getSize(find.byKey(ForgeKeys.copyDecklist)).height, 32);

      await _pump(tester, _t1.copyWith(changedArtworks: 0));
      expect(find.textContaining('artwork'), findsNothing);
      expect(find.text('Copier la decklist'), findsOneWidget);
    });

    testWidgets('AC-3 - Copier : presse-papiers, bouton et toast pendant 2 s', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _pump(tester, _t1);

      await tester.tap(find.byKey(ForgeKeys.copyDecklist));
      await tester.pump();
      expect(copied, ['1 Sol Ring']);
      expect(find.text('Decklist copiée'), findsOneWidget);
      expect(
        find.text('Decklist copiée — collez-la dans Moxfield, Archidekt…'),
        findsOneWidget,
      );
      expect(tester.getSize(find.byKey(ForgeKeys.copiedToast)).height, 40);

      await tester.pump(const Duration(milliseconds: 2100));
      expect(find.text('Copier la decklist'), findsOneWidget);
      expect(find.byKey(ForgeKeys.copiedToast), findsNothing);
    });

    testWidgets('AC-4 - Trois planches de 232 × 328, légendées, remplies', (
      tester,
    ) async {
      await _pump(tester, _t1);

      final sheets = find.byType(DoneSheet);
      expect(sheets, findsNWidgets(3));
      final paper = tester.getSize(find.byKey(ForgeKeys.doneSheet(0)));
      expect(paper.width, closeTo(232, .01));
      expect(paper.height, closeTo(232 * 297 / 210, .1));
      for (final caption in ['p. 1', 'p. 2', 'p. 3']) {
        expect(find.text(caption), findsOneWidget, reason: caption);
      }
      // 22 images ; la troisième planche a 5 places vides.
      expect(find.byKey(ForgeKeys.doneSlotImage), findsNWidgets(22));
      expect(find.byKey(ForgeKeys.doneSlotEmpty), findsNWidgets(5));
      // Pas de cellule ni de planche orange : l'orange est au primaire.
      final first = tester.getRect(find.byKey(ForgeKeys.doneSheet(0)));
      // FT-107 : barre de 64, marges du cadre web (16 / 20 / 28).
      expect(first.left, 20);
    });

    testWidgets(
      'FT-131 AC-10 - À 3 mm, l’image prolongée couvre toute la tuile',
      (tester) async {
        final plan = _plan(9, bleed: Bleed.mm3);
        await _pump(
          tester,
          _t1.copyWith(
            outcome: ForgeOutcome(pdfs: [_pdf('deck-test.pdf', plan)]),
          ),
        );

        final slots = find.byKey(ForgeKeys.doneSlotImage);
        expect(slots, findsNWidgets(9));
        final sheet = tester.getRect(find.byKey(ForgeKeys.doneSheet(0)));
        final k = sheet.width / plan.grid.pageWidth;
        final tile = plan.grid.tile(0, 0);
        final first = tester.getRect(slots.first);
        expect(first.width, closeTo(tile.width * k, 1));
        expect(first.height, closeTo(tile.height * k, 1));
        expect(first.left - sheet.left, closeTo(tile.x * k, 1));
        for (final image in tester.widgetList<Image>(slots)) {
          final provider = image.image;
          expect(provider, isA<BleedImage>());
          expect((provider as BleedImage).bleed, closeTo(3 / 63, 1e-9));
        }
        // Plus de boîte à la couleur de bordure sous l'image.
        expect(
          find.descendant(
            of: find.byKey(ForgeKeys.doneSheet(0)),
            matching: find.byType(ColoredBox),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('AC-4 - Un clic sur une planche ouvre son PDF', (tester) async {
      final cubit = await _pump(
        tester,
        _t1.copyWith(
          outcome: ForgeOutcome(
            pdfs: [
              _pdf(
                'd-recto-verso.pdf',
                _plan(9, duplex: true),
                kind: PdfDocumentKind.duplex,
              ),
              _pdf('d-recto.pdf', _plan(4), kind: PdfDocumentKind.simplex),
            ],
          ),
        ),
      );

      expect(find.text('recto-verso · p. 1'), findsOneWidget);
      expect(find.text('recto · p. 1'), findsOneWidget);
      expect(find.text('2 planches'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.doneSheet(1)));
      verify(() => cubit.openPdfAt(1)).called(1);
      await tester.tap(find.byKey(ForgeKeys.doneSheet(0)));
      verify(() => cubit.openPdfAt(0)).called(1);
    });

    testWidgets('AC-5 - Barre de 42, repliée ; absente sans avertissement', (
      tester,
    ) async {
      await _pump(tester, _t1);

      final bar = find.byKey(ForgeKeys.doneWarningsBar);
      expect(tester.getSize(bar).height, 42);
      expect(find.text('Avertissements'), findsOneWidget);
      expect(find.text('(2)'), findsOneWidget);
      expect(
        find.text('— 1 ligne non reconnue, 1 carte introuvable'),
        findsOneWidget,
      );
      expect(find.text('Ligne non reconnue'), findsNothing);
      expect(tester.getRect(bar).bottom, closeTo(680 - 28, .01));

      await _pump(tester, _t1.copyWith(warnings: const ForgeWarnings()));
      expect(find.byKey(ForgeKeys.doneWarningsBar), findsNothing);
    });

    testWidgets('AC-6 - Dépliés : une rangée par avertissement, repli', (
      tester,
    ) async {
      final full = _t1.copyWith(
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
          upscaleSkipped: UpscaleSkipReason.failed,
          mpcUnavailable: 2,
        ),
      );
      await _pump(tester, full);
      await tester.tap(find.byKey(ForgeKeys.doneWarningsBar));
      await tester.pump();

      for (final text in [
        'Ligne non reconnue',
        'SB: 1 Deadly Dispute',
        'ligne 20 · ignorée',
        'Introuvable sur Scryfall',
        'Slaughter Specialist (PMID) 122p',
        'absente du PDF',
        'Upscale ignoré',
        // FT-138 AC-21.
        'MPC Autofill',
        "2 arts MPC Autofill ne sont pas disponibles ici : l'impression de "
            'la carte est utilisée.',
        'Modifier la decklist',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final panel = tester.getRect(find.byKey(ForgeKeys.doneWarningsPanel));
      expect(panel.left, 20);
      expect(panel.right, 960 - 20);
      expect(panel.bottom, closeTo(680 - 28 - 42, .01));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(ForgeKeys.doneWarningsBar));
      await tester.pump();
      expect(find.byKey(ForgeKeys.doneWarningsPanel), findsNothing);
    });

    testWidgets('AC-6 - « Modifier la decklist » ramène au Repos', (
      tester,
    ) async {
      final cubit = await _pump(tester, _t1);
      await tester.tap(find.byKey(ForgeKeys.doneWarningsBar));
      await tester.pump();
      await tester.tap(find.text('Modifier la decklist'));
      verify(cubit.editDecklist).called(1);
    });

    testWidgets('AC-7 - 800 × 600, et douze planches : rien ne déborde', (
      tester,
    ) async {
      await _pump(
        tester,
        _t1.copyWith(
          outcome: ForgeOutcome(pdfs: [_pdf('big.pdf', _plan(108))]),
        ),
        size: const Size(800, 600),
      );
      expect(find.text('12 planches'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final bar = tester.getRect(find.byKey(ForgeKeys.doneWarningsBar));
      expect(bar.bottom, lessThanOrEqualTo(600 - 20 + .01));
    });

    testWidgets('AC-8 - Copy interdite absente ; bandeau de résumé absent', (
      tester,
    ) async {
      await _pump(tester, _t1);
      for (final text in [
        'Ouvrir le PDF',
        'Copier la decklist actualisée',
        'Enregistrer en .txt…',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
      expect(find.byType(DoneView), findsOneWidget);
    });

    // FT-106 (W6) : le web large passe aussi par `DoneView`.
    testWidgets('AC-8 - Le web large passe par DoneView (FT-106)', (
      tester,
    ) async {
      await _pump(tester, _t1, isWeb: true, size: const Size(1280, 800));
      expect(find.byType(DoneView), findsOneWidget);
    });

    testWidgets(
      'AC-8 - Aucun PDF écrit : « Révéler » inactif, pas de planche',
      (tester) async {
        final cubit = await _pump(
          tester,
          _t1.copyWith(
            outcome: const ForgeOutcome(
              pdfs: [
                PdfOutcome(
                  path: '/out/x.pdf',
                  pageCount: 0,
                  bytes: 0,
                  paper: 'A4',
                  duplexPages: 0,
                ),
              ],
            ),
          ),
        );
        expect(find.byType(DoneSheet), findsNothing);
        await tester.tap(find.byKey(ForgeKeys.revealAll));
        verifyNever(cubit.reveal);
      },
    );
  });
}
