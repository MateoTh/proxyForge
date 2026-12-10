import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart'
    show NotFoundCard, UpscaleSkipReason;
import 'package:proxyforge/features/forge/domain/ports/page_renderer.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/page_thumbnail.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

/// Rendu factice : mémorise les pages demandées, rend le PNG transparent.
class FakePageRenderer implements PageRenderer {
  final List<int> pages = [];

  @override
  Future<Uint8List> render(
    PrintPlan plan,
    int page, {
    required int widthPx,
  }) async {
    pages.add(page);
    return kTransparentImage;
  }
}

const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/docs/proxyforge',
  skipUpscale: true,
  print: PrintSettings(paper: PaperSize.a4),
);

final _grid = PrintPlanner.grid(PaperSize.a4, Bleed.none);
const _front = PrintPage(side: PageSide.front, slots: [], cutMarks: []);
const _back = PrintPage(side: PageSide.back, slots: [], cutMarks: []);

final _plan = PrintPlan(
  grid: _grid,
  pages: const [_front, _back],
  cardCount: 71,
  duplexPageCount: 2,
);

final _done = ForgeState(
  settings: _settings,
  engine: const EngineUnavailable(),
  cache: sampleCache,
  phase: ForgePhase.done,
  input: const PastedDecklist('1 Kambal, Profiteering Mayor (OTJ) 211'),
  summary: const RunSummary(lineCount: 68, cardCount: 71),
  outcome: ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/docs/proxyforge/deck-test.pdf',
        pageCount: 2,
        bytes: 24000000,
        paper: 'A4',
        duplexPages: 2,
        plan: _plan,
      ),
    ],
  ),
  warnings: const ForgeWarnings(
    unrecognized: [
      UnrecognizedLine(lineNumber: 1, raw: 'Deck'),
      UnrecognizedLine(lineNumber: 9, raw: 'Sideboard'),
    ],
    notFound: [
      NotFoundCard(
        name: 'Slaughter Specialist',
        setCode: 'pmid',
        number: '122p',
      ),
    ],
    upscaleSkipped: UpscaleSkipReason.skippedByUser,
  ),
);

Widget _app(ForgeCubit cubit, PageRenderer renderer) => MaterialApp(
  theme: forgeTheme(Brightness.light),
  home: BlocProvider<ForgeCubit>.value(
    value: cubit,
    child: MobileForgePage(
      thumbnailImage: fakeThumbnail,
      pageRenderer: renderer,
    ),
  ),
);

Future<(MockForgeCubit, FakePageRenderer)> _pump(
  WidgetTester tester,
  ForgeState state,
) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  final renderer = FakePageRenderer();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(_app(cubit, renderer));
  // Les vignettes se rendent de façon asynchrone.
  await tester.pump();
  await tester.pump();
  return (cubit, renderer);
}

bool _isEnabled(WidgetTester tester, Finder finder) {
  final button = tester.widget<ButtonStyleButton>(
    find
        .ancestor(
          of: finder,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        )
        .first,
  );
  return button.enabled;
}

void main() {
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-046 AC-2 — carte de succès et section Aperçu', () {
    testWidgets('AC-2 - Done shows the success card and the page preview', (
      tester,
    ) async {
      await _pump(tester, _done);

      // FT-101 (MB4) : statut, héros, ligne de fichier ; plus d'APERÇU.
      expect(find.text("Proxies d'un deck"), findsOneWidget);
      expect(find.text('Terminé'), findsOneWidget);
      expect(find.text('1 planche'), findsOneWidget);
      expect(find.text('deck-test.pdf'), findsOneWidget);
      expect(
        find.text(' · 71 cartes · ${formatBytes(24000000)}'),
        findsOneWidget,
      );
      expect(find.text('APERÇU'), findsNothing);
    });
  });

  group('FT-046 AC-3 — vignettes', () {
    testWidgets(
      'AC-3 - Thumbnails are rendered through the injected renderer',
      (tester) async {
        final (_, renderer) = await _pump(tester, _done);

        // FT-101 (MB4) : les planches sont dessinées depuis le plan, une
        // par feuille (son recto), sans passer par le rendu de pages.
        expect(find.byType(PageThumbnail), findsNothing);
        expect(find.byType(DoneSheet), findsOneWidget);
        expect(find.text('p. 1'), findsOneWidget);
        expect(renderer.pages, isEmpty);
        expect(tester.getSize(find.byKey(ForgeKeys.doneSheet(0))).width, 110);
      },
    );
  });

  group('FT-046 AC-5 — actions', () {
    testWidgets('AC-5 - Actions call the cubit', (tester) async {
      final (cubit, _) = await _pump(tester, _done);
      when(cubit.sharePdf).thenAnswer((_) async {});

      expect(_isEnabled(tester, find.text('Partager le PDF')), isTrue);
      await tester.tap(find.byKey(MobileKeys.sharePdfButton));
      await tester.tap(find.byKey(MobileKeys.newDecklistButton));

      verify(cubit.sharePdf).called(1);
      verify(cubit.newDecklist).called(1);
      expect(find.text('Partager la decklist'), findsNothing);
    });

    testWidgets(
      'AC-5 (FT-049 AC-7) - Copier la decklist actualisée writes the clipboard',
      (tester) async {
        String? copied;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String?;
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
        await _pump(tester, _done);

        expect(find.text('Copier'), findsOneWidget);
        await tester.tap(find.byKey(MobileKeys.copyDecklistButton));
        await tester.pump();

        expect(copied, '1 Kambal, Profiteering Mayor (OTJ) 211');
        expect(find.text('Decklist copiée'), findsOneWidget);
      },
    );

    testWidgets('AC-5 - An empty PDF disables sharing and hides the preview', (
      tester,
    ) async {
      await _pump(
        tester,
        _done.copyWith(
          outcome: const ForgeOutcome(
            pdfs: [
              PdfOutcome(
                path: '/docs/proxyforge/deck-test.pdf',
                pageCount: 0,
                bytes: 0,
                paper: 'A4',
                duplexPages: 0,
              ),
            ],
          ),
        ),
      );

      expect(_isEnabled(tester, find.text('Partager le PDF')), isFalse);
      expect(find.text('APERÇU'), findsNothing);
      expect(find.byType(PageThumbnail), findsNothing);
    });
  });

  group('FT-054 AC-6 — deux fichiers PDF', () {
    final duplexPlan = PrintPlan(
      grid: _grid,
      pages: const [_front, _back],
      cardCount: 9,
      duplexPageCount: 2,
    );
    final simplexPlan = PrintPlan(
      grid: _grid,
      pages: const [_front, _front, _front],
      cardCount: 20,
      duplexPageCount: 0,
    );
    final twoFiles = _done.copyWith(
      outcome: ForgeOutcome(
        pdfs: [
          PdfOutcome(
            path: '/docs/proxyforge/deck-test-recto-verso.pdf',
            pageCount: 2,
            bytes: 12000000,
            paper: 'A4',
            duplexPages: 2,
            kind: PdfDocumentKind.duplex,
            plan: duplexPlan,
          ),
          PdfOutcome(
            path: '/docs/proxyforge/deck-test-recto.pdf',
            pageCount: 3,
            bytes: 18000000,
            paper: 'A4',
            duplexPages: 0,
            kind: PdfDocumentKind.simplex,
            plan: simplexPlan,
          ),
        ],
      ),
    );

    testWidgets('AC-6 - Une carte et une section Aperçu par fichier', (
      tester,
    ) async {
      final (_, renderer) = await _pump(tester, twoFiles);

      expect(find.text('deck-test-recto-verso.pdf'), findsOneWidget);
      expect(find.text('deck-test-recto.pdf'), findsOneWidget);
      // FT-101 (MB4) : une ligne par fichier, les planches à la suite,
      // numérotées dans leur fichier.
      expect(find.text('4 planches'), findsOneWidget);
      expect(find.text('recto-verso · p. 1'), findsOneWidget);
      expect(find.text('recto · p. 1'), findsOneWidget);
      expect(find.text('recto · p. 2'), findsOneWidget);
      expect(find.text('recto · p. 3'), findsOneWidget);
      expect(find.byType(DoneSheet), findsNWidgets(4));
      expect(renderer.pages, isEmpty);
    });

    testWidgets('AC-6 - Le pied partage les deux fichiers', (tester) async {
      final (cubit, _) = await _pump(tester, twoFiles);
      when(cubit.sharePdf).thenAnswer((_) async {});

      expect(find.text('Partager les PDF'), findsOneWidget);
      expect(find.text('Partager le PDF'), findsNothing);
      expect(_isEnabled(tester, find.text('Partager les PDF')), isTrue);

      await tester.tap(find.byKey(MobileKeys.sharePdfButton));
      verify(cubit.sharePdf).called(1);
    });
  });

  group('FT-046 AC-6 — avertissements', () {
    testWidgets('AC-6 - Warnings collapse and expand, upscale is ignored', (
      tester,
    ) async {
      await _pump(tester, _done);

      expect(find.text('Avertissements'), findsOneWidget);
      expect(find.text('(3)'), findsOneWidget);
      expect(find.text('Lignes non reconnues'), findsNothing);
      expect(find.text('Upscale ignoré'), findsNothing);

      await tester.tap(find.byKey(MobileKeys.warningsRow));
      await tester.pumpAndSettle();

      expect(find.text('Lignes non reconnues'), findsOneWidget);
      expect(find.text('Introuvables sur Scryfall'), findsOneWidget);
      expect(find.text('Deck'), findsOneWidget);
      expect(find.text('(PMID) 122p'), findsOneWidget);
      expect(find.text('Slaughter Specialist — carte ignorée'), findsOneWidget);
      expect(find.text('Upscale ignoré'), findsNothing);

      await tester.tap(find.byKey(MobileKeys.warningsRow));
      await tester.pumpAndSettle();

      expect(find.text('Lignes non reconnues'), findsNothing);
    });

    testWidgets('AC-6 - Only the upscale warning: no row', (tester) async {
      await _pump(
        tester,
        _done.copyWith(
          warnings: const ForgeWarnings(
            upscaleSkipped: UpscaleSkipReason.skippedByUser,
          ),
        ),
      );

      expect(find.byKey(MobileKeys.warningsRow), findsNothing);
      expect(find.text('Avertissements'), findsNothing);
    });
  });
}
