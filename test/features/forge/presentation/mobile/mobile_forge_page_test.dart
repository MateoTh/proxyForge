import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/web_home_support.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

/// Maquette iPhone : cadre 402 × 874 (`refs/mobile/`, `data-om-starter="ios-frame"`).
const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/docs/proxyforge',
  skipUpscale: true,
  output: OutputKind.pdf,
  print: PrintSettings(paper: PaperSize.a4, backPreset: BackPreset.classic),
);

const _idle = ForgeState(
  settings: _settings,
  engine: EngineUnavailable(),
  cache: sampleCache,
);

const _deck = '1 Sol Ring (C21) 263';

final _pasted = _idle.copyWith(input: const PastedDecklist(_deck));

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
    StepProgress(step: ForgeStep.upscale, status: StepStatus.skipped),
    StepProgress(step: ForgeStep.zip, status: StepStatus.todo),
  ],
);

final _runningIndeterminate = _running.copyWith(
  steps: const [
    StepProgress(step: ForgeStep.parse, status: StepStatus.done),
    StepProgress(step: ForgeStep.resolve, status: StepStatus.done),
    StepProgress(step: ForgeStep.download, status: StepStatus.done),
    StepProgress(step: ForgeStep.upscale, status: StepStatus.skipped),
    StepProgress(
      step: ForgeStep.zip,
      status: StepStatus.active,
      detail: 'page 5 / 8',
    ),
  ],
);

final _unreachable = _pasted.copyWith(
  phase: ForgePhase.failed,
  failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
);

final _noCard = _pasted.copyWith(
  phase: ForgePhase.failed,
  failure: const NoCardRecognized(lineCount: 6),
);

Widget _app(ForgeCubit cubit, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: forgeTheme(Brightness.light),
    darkTheme: forgeTheme(Brightness.dark),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    themeAnimationDuration: Duration.zero,
    home: BlocProvider<ForgeCubit>.value(
      value: cubit,
      child: const MobileForgePage(),
    ),
  );
}

Future<MockForgeCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(_app(cubit, brightness: brightness));
  return cubit;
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

  group('FT-044 AC-1 — Repos', () {
    testWidgets(
      'AC-1 - Idle without decklist shows the form, Forger disabled',
      (tester) async {
        await _pump(tester, _idle);

        expect(find.text('proxyforge'), findsOneWidget);
        expect(find.byKey(MobileKeys.settingsButton), findsOneWidget);
        expect(find.text('DECKLIST'), findsOneWidget);
        expect(find.text('Coller'), findsOneWidget);
        expect(find.byKey(MobileKeys.decklistField), findsOneWidget);
        expect(find.text('Sortie'), findsOneWidget);
        expect(find.text('Recto-verso'), findsOneWidget);
        expect(find.text('Jetons'), findsOneWidget);
        expect(find.textContaining('Impression en'), findsOneWidget);
        expect(find.text('Forger'), findsOneWidget);
        expect(_isEnabled(tester, find.text('Forger')), isFalse);
      },
    );

    testWidgets('AC-1 - A pasted decklist fills the field and enables Forger', (
      tester,
    ) async {
      await _pump(tester, _pasted);

      final field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(MobileKeys.decklistField),
          matching: find.byType(TextField),
        ),
      );
      expect(field.controller!.text, _deck);
      expect(_isEnabled(tester, find.text('Forger')), isTrue);
    });

    testWidgets('AC-1 - Dark theme paints the dark background', (tester) async {
      await _pump(tester, _idle, brightness: Brightness.dark);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, ForgeColors.dark.bg);
    });
  });

  group('FT-044 AC-2 — row values', () {
    testWidgets('AC-2 - Rows show the derived values', (tester) async {
      await _pump(tester, _idle);

      expect(find.text('PDF · A4'), findsOneWidget);
      expect(find.text('Dos Classique'), findsOneWidget);
      expect(find.text('Détection auto'), findsOneWidget);
    });
  });

  group('FT-044 AC-3 — actions', () {
    testWidgets('AC-3 - Coller reads the clipboard into the decklist', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': '4 Lightning Bolt (2ED) 162'};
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
      final cubit = await _pump(tester, _idle);

      await tester.tap(find.byKey(MobileKeys.pasteButton));
      await tester.pump();

      verify(() => cubit.pasteText('4 Lightning Bolt (2ED) 162')).called(1);
    });

    testWidgets('AC-3 - Typing forwards to pasteText', (tester) async {
      final cubit = await _pump(tester, _idle);

      await tester.enterText(find.byKey(MobileKeys.decklistField), _deck);

      verify(() => cubit.pasteText(_deck)).called(1);
    });

    testWidgets('AC-3 (FT-049) - Forger runs the pipeline', (tester) async {
      final cubit = await _pump(tester, _pasted);
      when(cubit.forge).thenAnswer((_) async {});

      await tester.tap(find.byKey(MobileKeys.forgeButton));

      verify(cubit.forge).called(1);
    });

    testWidgets('AC-3 (FT-049) - Visualiser les cartes opens the preview', (
      tester,
    ) async {
      final cubit = await _pump(tester, _pasted);
      when(cubit.openPreview).thenAnswer((_) async {});

      expect(find.text('Visualiser les cartes'), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.previewCardsButton));

      verify(cubit.openPreview).called(1);
    });

    testWidgets('AC-3 (FT-049) - Both buttons are disabled without decklist', (
      tester,
    ) async {
      await _pump(tester, _idle);

      expect(_isEnabled(tester, find.text('Visualiser les cartes')), isFalse);
      expect(_isEnabled(tester, find.text('Forger')), isFalse);
    });

    testWidgets('AC-3 - Gear, Sortie and Recto-verso open settings', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);

      await tester.tap(find.byKey(MobileKeys.settingsButton));
      await tester.tap(find.byKey(MobileKeys.rowOutput));
      await tester.tap(find.byKey(MobileKeys.rowBack));

      verify(cubit.openSettings).called(3);
    });
  });

  group('FT-044 AC-4 — En cours', () {
    testWidgets('AC-4 - Running shows summary, four steps and the band', (
      tester,
    ) async {
      final cubit = await _pump(tester, _running);

      expect(find.text('Decklist collée'), findsOneWidget);
      expect(
        find.text('68 lignes, 71 cartes · PDF A4 recto-verso'),
        findsOneWidget,
      );
      expect(find.text('Parsing de la decklist'), findsOneWidget);
      expect(find.text('Résolution Scryfall'), findsOneWidget);
      expect(find.text('Construction du PDF'), findsOneWidget);
      expect(find.text('Upscale'), findsNothing);
      expect(find.byKey(MobileKeys.stepRow(ForgeStep.upscale)), findsNothing);
      expect(find.text('64 cartes uniques, lot 1/1'), findsOneWidget);
      expect(
        // Corrigé : quitter l'app suspend le pipeline (iOS, et Android sans
        // service au premier plan) — la copy ne promet plus l'arrière-plan.
        find.text('Gardez l’application ouverte jusqu’à la fin de la forge.'),
        findsOneWidget,
      );

      // Bandeau : titre de l'étape active, détail sans parenthèse, barre.
      final band = find.byKey(MobileKeys.band);
      expect(
        find.descendant(of: band, matching: find.text('Téléchargement')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: band, matching: find.text('41 / 64 images')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(find.byKey(MobileKeys.bandBar))
            .value,
        closeTo(41 / 64, 1e-9),
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(MobileKeys.stepBar(ForgeStep.download)),
            )
            .value,
        closeTo(41 / 64, 1e-9),
      );
      expect(find.byKey(MobileKeys.forgeButton), findsNothing);

      when(cubit.cancel).thenAnswer((_) async {});
      await tester.tap(find.byKey(MobileKeys.cancelButton));
      verify(cubit.cancel).called(1);
    });

    testWidgets('AC-4 - An indeterminate step renders indeterminate bars', (
      tester,
    ) async {
      await _pump(tester, _runningIndeterminate);

      expect(
        tester
            .widget<LinearProgressIndicator>(find.byKey(MobileKeys.bandBar))
            .value,
        isNull,
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(MobileKeys.stepBar(ForgeStep.zip)),
            )
            .value,
        isNull,
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.band),
          matching: find.text('Construction du PDF'),
        ),
        findsOneWidget,
      );
    });
  });

  group('FT-044 AC-5 — Erreur bloquante', () {
    testWidgets('AC-5 - Retryable failure shows both actions, hides rows', (
      tester,
    ) async {
      final cubit = await _pump(tester, _unreachable);

      expect(find.text('Scryfall injoignable'), findsOneWidget);
      expect(find.textContaining('après 3 tentatives'), findsOneWidget);
      expect(find.byKey(MobileKeys.retryButton), findsOneWidget);
      expect(find.byKey(MobileKeys.editButton), findsOneWidget);
      expect(find.byKey(MobileKeys.rowOutput), findsNothing);
      expect(_isEnabled(tester, find.text('Forger')), isTrue);

      when(cubit.retry).thenAnswer((_) async {});
      await tester.tap(find.byKey(MobileKeys.retryButton));
      verify(cubit.retry).called(1);
    });

    testWidgets('AC-5 - Modifier la decklist focuses the field', (
      tester,
    ) async {
      await _pump(tester, _unreachable);

      await tester.tap(find.byKey(MobileKeys.editButton));
      await tester.pump();

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isTrue);
    });

    testWidgets('AC-5 - Non-retryable failure hides Réessayer', (tester) async {
      await _pump(tester, _noCard);

      expect(find.text('Aucune carte reconnue'), findsOneWidget);
      expect(find.byKey(MobileKeys.retryButton), findsNothing);
      expect(find.byKey(MobileKeys.editButton), findsOneWidget);
    });
  });

  // FT-044 AC-6 (placeholders `preview` / `done`) : levé par FT-045 et
  // FT-046, qui rendent ces phases — voir `mobile_preview_test.dart` et
  // `mobile_done_test.dart`.

  group('FT-050 AC-1/AC-2 — ligne de navigation désactivée', () {
    Color colorOf(WidgetTester tester, Key row, String text) => tester
        .widget<Text>(
          find.descendant(of: find.byKey(row), matching: find.text(text)),
        )
        .style!
        .color!;

    Color iconColorOf(WidgetTester tester, Key row) => tester
        .widget<Icon>(
          find
              .descendant(of: find.byKey(row), matching: find.byType(Icon))
              .first,
        )
        .color!;

    testWidgets(
      'AC-2 - Without a decklist the tokens row is greyed and inert',
      (tester) async {
        final cubit = await _pump(tester, _idle);

        expect(
          colorOf(tester, MobileKeys.rowTokens, 'Jetons'),
          ForgeColors.light.fg4,
        );
        expect(
          colorOf(tester, MobileKeys.rowTokens, 'Détection auto'),
          ForgeColors.light.fg4,
        );
        expect(
          iconColorOf(tester, MobileKeys.rowTokens),
          ForgeColors.light.fg4,
        );

        await tester.tap(find.byKey(MobileKeys.rowTokens));
        verifyNever(() => cubit.openPreview(tokens: any(named: 'tokens')));

        // Les Réglages restent accessibles sans decklist.
        expect(
          colorOf(tester, MobileKeys.rowOutput, 'Sortie'),
          ForgeColors.light.fg1,
        );
        expect(
          colorOf(tester, MobileKeys.rowBack, 'Recto-verso'),
          ForgeColors.light.fg1,
        );
      },
    );

    testWidgets('AC-1/AC-2 - With a decklist the tokens row is active', (
      tester,
    ) async {
      final cubit = await _pump(tester, _pasted);
      when(() => cubit.openPreview(tokens: true)).thenAnswer((_) async {});

      expect(
        colorOf(tester, MobileKeys.rowTokens, 'Jetons'),
        ForgeColors.light.fg1,
      );
      expect(
        colorOf(tester, MobileKeys.rowTokens, 'Détection auto'),
        ForgeColors.light.fg3,
      );
      expect(iconColorOf(tester, MobileKeys.rowTokens), ForgeColors.light.fg3);

      await tester.tap(find.byKey(MobileKeys.rowTokens));
      verify(() => cubit.openPreview(tokens: true)).called(1);
    });
  });

  // FT-091 AC-10 : avec les vraies polices, la barre du haut et les boutons
  // ne débordent pas en 375 × 812.
  group('FT-091 AC-10 — polices embarquées, 375 × 812', () {
    setUpAll(loadBundledFonts);

    final done = _pasted.copyWith(
      phase: ForgePhase.done,
      summary: const RunSummary(lineCount: 68, cardCount: 71),
      outcome: const ForgeOutcome(
        pdfs: [
          PdfOutcome(
            path: '/docs/proxyforge/deck.pdf',
            pageCount: 8,
            bytes: 52000000,
            paper: 'A4',
            duplexPages: 8,
          ),
        ],
      ),
    );

    for (final (name, state) in [
      ('accueil', _idle),
      ('decklist collée', _pasted),
      ('En cours', _running),
      ('Terminé', done),
      ('échec', _unreachable),
    ]) {
      testWidgets('AC-10 - $name : aucun débordement', (tester) async {
        await _pump(tester, state);
        tester.view.physicalSize = const Size(375, 812);
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
