import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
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
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/screens/mobile_welcome_screen.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

/// FT-101 : flux mobile (maquette page 6, MB1 à MB4).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(390, 844);

const _deck = '''1 Kambal, Profiteering Mayor (OTJ) 211
4 Lightning Bolt (2ED) 162
SB: 1 Deadly Dispute''';

const _idle = ForgeState(
  settings: ForgeSettings(
    outputDir: '/docs/proxyforge',
    skipUpscale: true,
    print: PrintSettings(
      paper: PaperSize.a4,
      backPreset: BackPreset.classic,
      backImagePath: '/cache/backs/classic.jpg',
    ),
  ),
  engine: EngineUnavailable(),
  cache: sampleCache,
);

final _pasted = _idle.copyWith(input: const PastedDecklist(_deck));

final _running = _pasted.copyWith(
  phase: ForgePhase.running,
  input: const FileDecklist(name: 'deck-test.txt', text: _deck),
  summary: const RunSummary(lineCount: 19, cardCount: 23),
  steps: const [
    StepProgress(
      step: ForgeStep.parse,
      status: StepStatus.done,
      detail: '19 lignes, 23 cartes',
    ),
    StepProgress(step: ForgeStep.resolve, status: StepStatus.done),
    StepProgress(step: ForgeStep.download, status: StepStatus.active),
    StepProgress(step: ForgeStep.upscale, status: StepStatus.skipped),
    StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
  ],
  run: RunProgress(
    images: [
      for (var i = 0; i < 19; i++)
        RunImage(name: 'Carte $i', path: i < 11 ? '/cache/c$i.jpg' : null),
    ],
    done: 11,
    total: 19,
    fraction: 11 / 19,
    found: 18,
    cacheHits: 7,
    imageCount: 19,
  ),
);

PrintPlan _plan(int sheets) {
  final grid = PrintPlanner.grid(PaperSize.a4, Bleed.none);
  return PrintPlan(
    grid: grid,
    cardCount: sheets * 9,
    pages: [
      for (var s = 0; s < sheets; s++)
        PrintPage(
          side: PageSide.front,
          cutMarks: const [],
          slots: [
            for (var row = 0; row < grid.rows; row++)
              for (var column = 0; column < grid.columns; column++)
                PrintSlot(
                  column: column,
                  row: row,
                  tile: grid.tile(column, row),
                  card: grid.card(column, row),
                  imagePath: '/cache/x.jpg',
                  bleedColor: BorderColor.black,
                ),
          ],
        ),
    ],
  );
}

ForgeState _done({int changed = 1}) => _pasted.copyWith(
  phase: ForgePhase.done,
  input: const FileDecklist(name: 'deck-test.txt', text: _deck),
  summary: const RunSummary(lineCount: 20, cardCount: 22),
  outcome: ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/docs/proxyforge/deck-test.pdf',
        pageCount: 3,
        bytes: 8000000,
        paper: 'A4',
        duplexPages: 0,
        plan: _plan(3),
      ),
    ],
  ),
  warnings: const ForgeWarnings(
    unrecognized: [
      UnrecognizedLine(lineNumber: 20, raw: 'SB: 1 Deadly Dispute'),
    ],
    notFound: [NotFoundCard(name: 'Slaughter Specialist')],
  ),
  changedArtworks: changed,
);

Future<_MockCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.sharePdf()).thenAnswer((_) async {});
  when(() => cubit.cancel()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        // Comme dans l'app : un Accueil derrière le Repos (FT-070).
        child: MobileForgePage(
          thumbnailImage: fakeThumbnail,
          isWeb: false,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).first).style!;

void main() {
  group('FT-101 — copy', () {
    test('AC-3 - lignes non reconnues, puces, note, titre du deck', () {
      expect(
        mobileUnrecognizedLabel(const [
          UnrecognizedLine(lineNumber: 20, raw: 'x'),
        ]),
        'Ligne 20 non reconnue',
      );
      expect(
        mobileUnrecognizedLabel(const [
          UnrecognizedLine(lineNumber: 2, raw: 'x'),
          UnrecognizedLine(lineNumber: 5, raw: 'y'),
        ]),
        '2 lignes non reconnues',
      );
      expect(mobileUnrecognizedLabel(const []), isNull);
      expect(mobileSettingsChips(_idle.settings), [
        'Massicot · A4',
        'Recto-verso',
        'Dos Classique',
        'EN',
      ]);
      expect(
        mobileSettingsChips(
          _idle.settings.copyWith(
            preferredLanguage: CardLanguage.fr,
            print: _idle.settings.print.copyWith(
              duplex: Duplex.off,
              cutLayout: CutLayout.press,
            ),
          ),
        ),
        ['Presse · A4', 'Recto seul', 'FR'],
      );
      expect(
        mobileUpscaleNote,
        'Impression en 745 × 1040. L’upscale ×2 à ×4 se fait sur '
        'proxyforge Desktop.',
      );
      expect(clearDecklistLabel, 'Effacer');
      expect(copyShortLabel, 'Copier');
      expect(
        mobileDeckTitle(const FileDecklist(name: 'deck-test.txt', text: _deck)),
        'deck-test',
      );
      expect(mobileDeckTitle(const PastedDecklist(_deck)), deckFlowTitle);
    });
  });

  group('FT-101 — MB1 accueil', () {
    testWidgets('AC-2 - entrées sans pastille, imprimante dans l’entrée', (
      tester,
    ) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var deck = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: Scaffold(
            body: MobileWelcomeScreen(
              printer: const SavedPrinter(id: 'a', name: 'GB03'),
              onDeck: () => deck++,
              onTokens: () {},
            ),
          ),
        ),
      );
      final title = _style(tester, deckFlowTitle);
      expect(title.fontSize, ForgeSize.title);
      expect(title.fontWeight, FontWeight.w700);
      expect(_style(tester, 'proxyforge').fontSize, ForgeSize.title);
      expect(find.text('GB03 · dernière utilisée'), findsOneWidget);
      // L'imprimante est dans l'entrée, pas en bande à part.
      expect(
        find.descendant(
          of: find.byKey(TokenPrintKeys.tokensEntry),
          matching: find.byKey(TokenPrintKeys.printerStatus),
        ),
        findsOneWidget,
      );
      expect(find.byKey(MobileKeys.settingsButton), findsNothing);
      await tester.tap(find.byKey(TokenPrintKeys.deckEntry));
      expect(deck, 1);
    });
  });

  group('FT-101 — MB2 decklist', () {
    testWidgets('AC-3 - compteur, non reconnue, puces, note, pied', (
      tester,
    ) async {
      final cubit = await _pump(tester, _pasted);
      expect(find.text('2 cartes reconnues'), findsNothing);
      expect(find.text(recognizedCardsLabel(5)), findsOneWidget);
      expect(find.text('Ligne 3 non reconnue'), findsOneWidget);
      for (final chip in mobileSettingsChips(_idle.settings)) {
        expect(find.text(chip), findsOneWidget, reason: chip);
      }
      expect(find.text(mobileUpscaleNote), findsOneWidget);
      expect(find.text(changeArtworksLabel), findsOneWidget);
      // FT-103 : plus de ligne Jetons, les jetons sont dans l'Aperçu.
      expect(find.byKey(const Key('mobile.row.tokens')), findsNothing);
      for (final gone in [
        'DECKLIST',
        'Sortie',
        visualizeCardsLabel,
        'PDF · A4',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(find.byKey(MobileKeys.rowOutput), findsNothing);
      expect(find.byKey(MobileKeys.rowBack), findsNothing);
      // Les puces ouvrent les Réglages.
      await tester.tap(find.byKey(MobileKeys.settingsChips));
      verify(cubit.openSettings).called(1);
      expect(
        tester.getSize(find.byKey(MobileKeys.settingsChips)).height,
        greaterThanOrEqualTo(44),
      );
      // « Effacer » vide la decklist.
      await tester.tap(find.byKey(MobileKeys.clearButton));
      verify(() => cubit.pasteText('')).called(1);
      // Le pied : 48.
      expect(tester.getSize(find.byKey(MobileKeys.forgeButton)).height, 48);
      expect(
        tester.getSize(find.byKey(MobileKeys.previewCardsButton)).height,
        48,
      );
    });

    testWidgets('AC-1 - barre 56, titre en title gras', (tester) async {
      await _pump(tester, _pasted);
      final title = _style(tester, deckFlowTitle);
      expect(title.fontSize, ForgeSize.title);
      expect(title.fontWeight, FontWeight.w700);
      expect(
        tester.getSize(find.byKey(MobileKeys.settingsButton)),
        const Size(44, 44),
      );
      final bar = find.ancestor(
        of: find.byKey(MobileKeys.settingsButton),
        matching: find.byWidgetPredicate(
          (w) => w is SizedBox && w.height == 56,
        ),
      );
      expect(bar, findsOneWidget);
    });
  });

  group('FT-101 — MB3 en cours', () {
    testWidgets('AC-4 - héros, étapes, vignettes, Annuler', (tester) async {
      final cubit = await _pump(tester, _running);
      expect(find.text('11 / 19'), findsOneWidget);
      expect(find.text('images'), findsOneWidget);
      expect(_style(tester, '11 / 19').fontSize, ForgeSize.hero);
      expect(find.text('deck-test'), findsOneWidget);
      expect(find.byKey(MobileKeys.settingsButton), findsNothing);
      // Quatre étapes, sans l'upscale.
      for (final step in ['01', '02', '03', '04']) {
        expect(find.text(step), findsOneWidget, reason: step);
      }
      expect(find.text(stepTitle(ForgeStep.upscale)), findsNothing);
      expect(find.text(cacheHitsDetail(7)), findsOneWidget);
      expect(find.byKey(MobileKeys.runGrid), findsOneWidget);
      expect(find.text(mobileRunningHelp), findsOneWidget);
      final cancel = find.byKey(MobileKeys.cancelButton);
      expect(tester.getSize(cancel).height, 48);
      await tester.tap(cancel);
      verify(cubit.cancel).called(1);
    });
  });

  group('FT-101 — MB4 terminé', () {
    testWidgets('AC-5 - statut, héros, planches, avertissements, pied', (
      tester,
    ) async {
      final cubit = await _pump(tester, _done());
      expect(find.text(doneStatusLabel), findsOneWidget);
      expect(find.text('3 planches'), findsOneWidget);
      expect(_style(tester, '3 planches').fontSize, ForgeSize.screen);
      expect(find.text('deck-test.pdf'), findsOneWidget);
      expect(find.byType(DoneSheet), findsNWidgets(3));
      final sheet = tester.getSize(find.byKey(ForgeKeys.doneSheet(0)));
      expect(sheet.width, 110);
      expect(find.text('p. 1'), findsOneWidget);
      expect(find.text('Avertissements'), findsOneWidget);
      expect(find.text(changedArtworksLabel(1)!), findsOneWidget);
      expect(find.text(copyShortLabel), findsOneWidget);
      for (final gone in [
        'APERÇU',
        'Recto 1',
        'Copier la decklist actualisée',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(tester.getSize(find.byKey(MobileKeys.sharePdfButton)).height, 48);
      expect(
        tester.getSize(find.byKey(MobileKeys.newDecklistButton)).height,
        48,
      );
      await tester.tap(find.byKey(ForgeKeys.doneSheet(0)));
      verify(cubit.sharePdf).called(1);
    });

    testWidgets('AC-5 - sans artwork changé : « Copier » seul', (tester) async {
      await _pump(tester, _done(changed: 0));
      expect(find.text(copyShortLabel), findsOneWidget);
      expect(find.textContaining('artwork'), findsNothing);
    });
  });
}
