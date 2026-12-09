import 'package:bloc_test/bloc_test.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/token_pairer.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_segmented.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';
import 'package:proxyforge/features/forge/presentation/widgets/token_section.dart';
import 'package:proxyforge/features/forge/presentation/widgets/back_picker_panel.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart'
    show NotFoundCard, UpscaleSkipReason;
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/skeleton.dart';
import 'package:proxyforge/features/forge/presentation/widgets/warnings_bar.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/app/app_info.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../support/fixtures.dart';
import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

/// PNG 1×1 transparent : vignette factice pour ne pas toucher le réseau.
final Uint8List kTransparentImage = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

// Maquette 960×680 ; FT-039 ajoute la barre de marque de 38px en tête, donc on
// laisse au contenu sa hauteur d'avant (680) sous la barre.
const _windowSize = Size(960, 680 + BrandBar.height);

const _idle = ForgeState(
  // FT-053 : le défaut est le PDF seul ; les scénarios ZIP + PDF (FT-002,
  // FT-012) le demandent donc explicitement.
  settings: ForgeSettings(
    outputDir: '/out',
    model: 'upscayl-standard-4x',
    output: OutputKind.both,
  ),
  engine: readyEngine,
  cache: sampleCache,
);

final _running = _idle.copyWith(
  phase: ForgePhase.running,
  input: const FileDecklist(name: 'deck-test.txt', text: '…'),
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
    StepProgress(step: ForgeStep.upscale, status: StepStatus.todo, detail: ''),
    StepProgress(step: ForgeStep.zip, status: StepStatus.todo, detail: ''),
  ],
);

final _done = _idle.copyWith(
  phase: ForgePhase.done,
  input: const FileDecklist(name: 'deck-test.txt', text: '…'),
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
    upscaleSkipped: UpscaleSkipReason.failed,
  ),
);

Widget _app(
  ForgeCubit cubit, {
  TargetPlatform? platform,
  Brightness brightness = Brightness.light,
}) {
  return MaterialApp(
    theme: forgeTheme(Brightness.light).copyWith(platform: platform),
    darkTheme: forgeTheme(Brightness.dark).copyWith(platform: platform),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    // MaterialApp anime les changements de thème : sans ça, la plateforme
    // Windows n'est visible qu'après 200 ms.
    themeAnimationDuration: Duration.zero,
    home: BlocProvider<ForgeCubit>.value(
      value: cubit,
      child: const ForgePage(),
    ),
  );
}

Future<MockForgeCubit> _pumpState(
  WidgetTester tester,
  ForgeState state, {
  TargetPlatform? platform,
}) async {
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(_app(cubit, platform: platform));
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
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  Future<void> setWindow(WidgetTester tester) async {
    tester.view.physicalSize = _windowSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('AC-1 - Idle screen shows the frozen copy', (tester) async {
    await setWindow(tester);
    await _pumpState(tester, _idle);

    for (final copy in [
      'Choisir un fichier…',
      'ou coller la decklist',
      'Échelle',
      '×2',
      '×3',
      '×4',
      'Réglages…',
      'Changer les artworks',
      'Forger',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    expect(find.textContaining('Déposez une decklist'), findsOneWidget);
    // FT-092 : plus de sélecteur de modèle ni d'état du moteur sur Repos.
    expect(find.text('Modèle'), findsNothing);
    expect(find.text('upscayl-standard-4x'), findsNothing);
    expect(find.text('Moteur d’upscale intégré'), findsNothing);
    expect(_isEnabled(tester, find.text('Forger')), isFalse);
    expect(find.text('Annuler'), findsNothing);
  });

  testWidgets('FT-039 AC-3 - Brand bar tops the screen', (tester) async {
    await setWindow(tester);
    await _pumpState(tester, _idle);
    expect(find.byType(BrandBar), findsOneWidget);
    expect(find.text('proxyforge'), findsOneWidget);
    // La barre coiffe le contenu : le champ decklist reste présent dessous.
    expect(find.byType(ProxyforgeMark), findsOneWidget);
  });

  testWidgets('AC-1 - Forger is enabled once a decklist is pasted', (
    tester,
  ) async {
    await setWindow(tester);
    await _pumpState(
      tester,
      _idle.copyWith(input: const PastedDecklist('1 Sol Ring (C21) 263')),
    );

    expect(_isEnabled(tester, find.text('Forger')), isTrue);
  });

  testWidgets(
    'FT-031 AC-5 - Bundled engine copy in Settings (FT-092 : plus sur Repos)',
    (tester) async {
      await setWindow(tester);
      const bundled = EngineReady(
        binaryPath: '/A/proxyforge.app/Contents/Helpers/upscayl-bin',
        modelsDir: '/A/proxyforge.app/Contents/Resources/engine/models',
        models: ['realesrgan-x4plus', 'realesrgan-x4plus-anime'],
        version: 'upscayl-bin-test',
      );
      await _pumpState(
        tester,
        _idle.copyWith(
          engine: bundled,
          settings: const ForgeSettings(
            outputDir: '/out',
            model: 'realesrgan-x4plus',
          ),
        ),
      );
      expect(find.text('Moteur d’upscale intégré'), findsNothing);
      expect(find.text('Upscayl détecté'), findsNothing);
      expect(find.textContaining('Contents/Helpers'), findsNothing);

      await _pumpState(
        tester,
        _idle.copyWith(
          engine: bundled,
          settingsOpen: true,
          settings: const ForgeSettings(
            outputDir: '/out',
            model: 'realesrgan-x4plus',
          ),
        ),
      );
      // Réglages v2 (FT-032) : Upscayl est dans l'onglet Installation.
      await tester.tap(
        find.byKey(ForgeKeys.settingsTab(SettingsTab.installation)),
      );
      await tester.pump();
      expect(find.text('Intégré à l’application'), findsOneWidget);
      expect(find.text('Détecté automatiquement'), findsOneWidget);
      expect(find.textContaining('Contents/Helpers'), findsNothing);
    },
  );

  testWidgets(
    'FT-036 AC-1/AC-2 - About group: version, copyright, attribution, Licences',
    (tester) async {
      await setWindow(tester);
      await _pumpState(tester, _idle.copyWith(settingsOpen: true));
      await tester.tap(
        find.byKey(ForgeKeys.settingsTab(SettingsTab.installation)),
      );
      await tester.pump();

      // _Group met le titre en majuscules.
      expect(find.text('À PROPOS'), findsOneWidget);
      expect(find.textContaining(appVersion), findsWidgets);
      expect(find.text(appCopyright), findsOneWidget);
      // Attributions légales visibles.
      expect(find.textContaining('AGPL-3.0'), findsWidgets);
      expect(find.textContaining('BSD-3'), findsWidgets);
      // Accès aux licences complètes.
      final licences = find.widgetWithText(ForgeSecondaryButton, 'Licences');
      expect(licences, findsOneWidget);

      await tester.ensureVisible(licences);
      await tester.pump();
      await tester.tap(licences);
      await tester.pumpAndSettle();
      // La page de licences native Flutter s'ouvre.
      expect(find.byType(LicensePage), findsOneWidget);
    },
  );

  testWidgets('AC-2 - Unavailable engine line', (tester) async {
    await setWindow(tester);
    await _pumpState(
      tester,
      _idle.copyWith(
        engine: const EngineUnavailable(),
        settings: const ForgeSettings(outputDir: '/out'),
      ),
    );

    expect(find.text('Moteur d’upscale indisponible'), findsOneWidget);
    expect(find.text('Continuer sans upscale'), findsOneWidget);
    expect(find.text('Upscayl détecté'), findsNothing);
  });

  testWidgets('AC-3 - Running screen shows summary, steps and Annuler', (
    tester,
  ) async {
    await setWindow(tester);
    await _pumpState(tester, _running);

    for (final copy in [
      'deck-test.txt',
      '— 68 lignes, 71 cartes',
      '×2 · upscayl-standard-4x · ZIP + PDF',
      'Parsing de la decklist',
      'Résolution Scryfall',
      'Téléchargement',
      'Upscale',
      'Fichiers de sortie',
      '41 / 64 images (23 depuis le cache)',
      'Annuler',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Forger'), findsNothing);
    expect(find.text('Choisir un fichier…'), findsNothing);
  });

  const zipOnly = ForgeOutcome(
    zip: ZipOutcome(
      path: '/out/deck-test.zip',
      fileCount: 71,
      bytes: 412000000,
    ),
  );
  const pdfOnly = ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/out/deck-test.pdf',
        pageCount: 8,
        bytes: 52000000,
        paper: 'A3',
        duplexPages: 8,
      ),
    ],
  );

  testWidgets('AC-3 (FT-012) - Done with two files (artboard C1)', (
    tester,
  ) async {
    await setWindow(tester);
    final cubit = await _pumpState(
      tester,
      _done,
      platform: TargetPlatform.macOS,
    );
    when(cubit.revealZip).thenAnswer((_) async {});
    when(cubit.revealPdf).thenAnswer((_) async {});
    when(cubit.openPdf).thenAnswer((_) async {});

    for (final copy in [
      'deck-test.zip',
      '— 71 fichiers, 412\u00a0Mo',
      'deck-test.pdf',
      '— 4 feuilles · A3 · recto-verso, 52\u00a0Mo',
      '/out',
      'Ouvrir le PDF',
      'Nouvelle decklist',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    expect(find.text('Révéler'), findsNWidgets(2));
    expect(find.text('Révéler dans le Finder'), findsNothing);
    expect(find.text('/out/deck-test.zip'), findsNothing);

    await tester.tap(find.byKey(ForgeKeys.revealZip));
    await tester.tap(find.byKey(ForgeKeys.revealPdf));
    await tester.tap(find.byKey(ForgeKeys.openPdf));
    verify(cubit.revealZip).called(1);
    verify(cubit.revealPdf).called(1);
    verify(cubit.openPdf).called(1);
  });

  testWidgets('AC-4 / AC-3 (FT-012) - ZIP only is the FT-002 banner (C2)', (
    tester,
  ) async {
    await setWindow(tester);
    await _pumpState(
      tester,
      _done.copyWith(outcome: zipOnly),
      platform: TargetPlatform.macOS,
    );

    expect(find.text('deck-test.zip'), findsOneWidget);
    expect(find.text('— 71 fichiers, 412\u00a0Mo'), findsOneWidget);
    expect(find.text('/out/deck-test.zip'), findsOneWidget);
    expect(find.text('Révéler dans le Finder'), findsOneWidget);
    expect(find.text('Nouvelle decklist'), findsOneWidget);
    expect(find.text('Ouvrir le PDF'), findsNothing);
    expect(find.text('Révéler'), findsNothing);

    await _pumpState(
      tester,
      _done.copyWith(outcome: zipOnly),
      platform: TargetPlatform.windows,
    );
    expect(find.text('Révéler dans l\u2019Explorateur'), findsOneWidget);
    expect(find.text('Révéler dans le Finder'), findsNothing);
  });

  testWidgets('AC-3 (FT-012) - PDF only opens the PDF (C3)', (tester) async {
    await setWindow(tester);
    final cubit = await _pumpState(
      tester,
      _done.copyWith(outcome: pdfOnly),
      platform: TargetPlatform.macOS,
    );
    when(cubit.openPdf).thenAnswer((_) async {});

    expect(find.text('deck-test.pdf'), findsOneWidget);
    expect(
      find.text('— 4 feuilles · A3 · recto-verso, 52\u00a0Mo'),
      findsOneWidget,
    );
    expect(find.text('/out/deck-test.pdf'), findsOneWidget);
    expect(find.text('Ouvrir le PDF'), findsOneWidget);
    expect(find.text('deck-test.zip'), findsNothing);
    expect(find.text('Révéler'), findsNothing);

    await tester.tap(find.byKey(ForgeKeys.openPdf));
    verify(cubit.openPdf).called(1);

    // Simple face : pas de « recto-verso », feuilles = pages.
    await _pumpState(
      tester,
      _done.copyWith(
        outcome: const ForgeOutcome(
          pdfs: [
            PdfOutcome(
              path: '/out/deck-test.pdf',
              pageCount: 1,
              bytes: 52000000,
              paper: 'A4',
              duplexPages: 0,
            ),
          ],
        ),
      ),
    );
    expect(find.text('— 1 feuille · A4, 52\u00a0Mo'), findsOneWidget);
  });

  group('FT-054 — deux PDF (cas C4)', () {
    const twoPdfs = ForgeOutcome(
      pdfs: [
        PdfOutcome(
          path: '/out/deck-test-recto-verso.pdf',
          pageCount: 4,
          bytes: 30000000,
          paper: 'A3',
          duplexPages: 4,
          kind: PdfDocumentKind.duplex,
        ),
        PdfOutcome(
          path: '/out/deck-test-recto.pdf',
          pageCount: 3,
          bytes: 22000000,
          paper: 'A3',
          duplexPages: 0,
          kind: PdfDocumentKind.simplex,
        ),
      ],
    );

    testWidgets('AC-5 - Une ligne par fichier, chacune avec « Ouvrir »', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(
        tester,
        _done.copyWith(outcome: twoPdfs),
        platform: TargetPlatform.macOS,
      );
      when(() => cubit.openPdfAt(any())).thenAnswer((_) async {});

      for (final copy in [
        'deck-test-recto-verso.pdf',
        '— 2 feuilles · A3 · recto-verso, 30\u00a0Mo',
        'deck-test-recto.pdf',
        '— 3 feuilles · A3, 22\u00a0Mo',
        '/out',
        'Révéler dans le Finder',
        'Nouvelle decklist',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.text('Ouvrir'), findsNWidgets(2));
      expect(find.text('Ouvrir le PDF'), findsNothing);

      await tester.tap(find.byKey(ForgeKeys.openPdfAt(0)));
      await tester.tap(find.byKey(ForgeKeys.openPdfAt(1)));
      verify(() => cubit.openPdfAt(0)).called(1);
      verify(() => cubit.openPdfAt(1)).called(1);
    });

    testWidgets('AC-5 - Le ZIP garde sa ligne « Révéler » devant les PDF', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(
        tester,
        _done.copyWith(
          outcome: ForgeOutcome(zip: zipOnly.zip, pdfs: twoPdfs.pdfs),
        ),
        platform: TargetPlatform.macOS,
      );
      when(cubit.revealZip).thenAnswer((_) async {});
      when(() => cubit.openPdfAt(any())).thenAnswer((_) async {});

      expect(find.text('deck-test.zip'), findsOneWidget);
      expect(find.text('Révéler'), findsOneWidget);
      expect(find.text('Ouvrir'), findsNWidgets(2));

      final zipLine = tester.getRect(find.byKey(ForgeKeys.revealZip));
      final firstPdf = tester.getRect(find.byKey(ForgeKeys.openPdfAt(0)));
      expect(zipLine.top, lessThan(firstPdf.top));
    });

    testWidgets('AC-5 - Un seul PDF laisse la bannière C3 intacte', (
      tester,
    ) async {
      await setWindow(tester);
      await _pumpState(
        tester,
        _done.copyWith(outcome: pdfOnly),
        platform: TargetPlatform.macOS,
      );

      expect(find.text('Ouvrir le PDF'), findsOneWidget);
      expect(find.text('Ouvrir'), findsNothing);
      expect(find.byKey(ForgeKeys.openPdfAt(0)), findsNothing);
    });
  });

  group('FT-052 — Copier la decklist actualisée', () {
    final rewritten = _done.copyWith(
      input: const PastedDecklist('1 Sol Ring (C21) 263\n// Jetons\n'),
    );

    testWidgets('AC-1 - The button sits in the banner in C1, C2 and C3', (
      tester,
    ) async {
      await setWindow(tester);
      for (final outcome in [_done.outcome!, zipOnly, pdfOnly]) {
        await _pumpState(
          tester,
          rewritten.copyWith(outcome: outcome),
          platform: TargetPlatform.macOS,
        );
        expect(
          find.text('Copier la decklist actualisée'),
          findsOneWidget,
          reason: 'sortie $outcome',
        );
        // Sur sa propre ligne, sous les rangées maquettées, aligné à droite.
        final copy = tester.getRect(find.byKey(ForgeKeys.copyDecklist));
        final others = tester.getRect(
          find.widgetWithText(OutlinedButton, 'Nouvelle decklist'),
        );
        expect(copy.top, greaterThan(others.bottom));
        expect(copy.right, closeTo(others.right, 1));
      }
    });

    testWidgets(
      'AC-1 / AC-2 - Copying writes the rewritten decklist and confirms',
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
        await setWindow(tester);
        await _pumpState(tester, rewritten, platform: TargetPlatform.macOS);

        await tester.tap(find.byKey(ForgeKeys.copyDecklist));
        await tester.pump();

        expect(copied, '1 Sol Ring (C21) 263\n// Jetons\n');
        expect(find.text('Decklist copiée'), findsOneWidget);
      },
    );
  });

  testWidgets(
    'AC-2 (FT-012) - Step 5 « Fichiers de sortie » with the ZIP note (artboard B)',
    (tester) async {
      await setWindow(tester);
      final steps = [
        for (final s in _running.steps)
          if (s.step == ForgeStep.download)
            s.copyWith(
              status: StepStatus.done,
              detail: '64 / 64 images (23 depuis le cache)',
            )
          else if (s.step == ForgeStep.upscale)
            s.copyWith(
              status: StepStatus.done,
              detail: 'upscayl-standard-4x, ×2',
            )
          else if (s.step == ForgeStep.zip)
            const StepProgress(
              step: ForgeStep.zip,
              status: StepStatus.active,
              detail: 'PDF · 12 / 60 images',
              fraction: 0.2,
              note: 'ZIP · 71 fichiers',
            )
          else
            s,
      ];
      await _pumpState(tester, _running.copyWith(steps: steps));

      expect(find.text('Fichiers de sortie'), findsOneWidget);
      expect(find.text('PDF · 12 / 60 images'), findsOneWidget);
      expect(find.text('ZIP · 71 fichiers'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('×2 · upscayl-standard-4x · ZIP + PDF'), findsOneWidget);
      expect(find.text('Construction du ZIP'), findsNothing);
    },
  );

  testWidgets(
    'AC-4 - Warnings panel lists the three sections and hides when empty',
    (tester) async {
      await setWindow(tester);
      await _pumpState(tester, _done);

      for (final copy in [
        'Avertissements',
        '(4)',
        'Lignes non reconnues',
        'Deck',
        'Sideboard',
        'Introuvables sur Scryfall',
        '(PMID) 122p',
        'Slaughter Specialist — carte ignorée dans le ZIP',
        'Upscale ignoré',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.textContaining('images brutes'), findsOneWidget);

      await _pumpState(tester, _done.copyWith(warnings: const ForgeWarnings()));
      expect(find.text('Avertissements'), findsNothing);
    },
  );

  testWidgets(
    'AC-4 (FT-017) - The warnings panel advises to fill the last sheet',
    (tester) async {
      await setWindow(tester);
      const fill = SheetFill(
        cards: 100,
        perSheet: 18,
        sheets: 6,
        free: 8,
        paper: 'A3',
      );
      await _pumpState(
        tester,
        _done.copyWith(warnings: _done.warnings.copyWith(sheetFill: fill)),
      );

      expect(
        find.text('(5)'),
        findsOneWidget,
        reason: '4 avertissements + feuille',
      );
      expect(find.text('Dernière feuille incomplète'), findsOneWidget);
      expect(
        find.text(
          '100 cartes, 6 feuilles A3 de 18 places : 8 places libres sur la '
          'dernière. Ajoutez 8 cartes pour la remplir.',
        ),
        findsOneWidget,
      );

      // Barre repliée de l'Aperçu : le résumé mentionne les places libres.
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: const Scaffold(
            body: WarningsBar(warnings: ForgeWarnings(sheetFill: fill)),
          ),
        ),
      );
      expect(find.text('(1)'), findsOneWidget);
      expect(find.text('— 8 places libres'), findsOneWidget);
    },
  );

  testWidgets('AC-5 - Error card copy and retry visibility', (tester) async {
    await setWindow(tester);
    await _pumpState(
      tester,
      _idle.copyWith(
        phase: ForgePhase.failed,
        input: const PastedDecklist('1 Sol Ring (C21) 263'),
        failure: const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
      ),
    );

    expect(find.text('Scryfall injoignable'), findsOneWidget);
    expect(find.textContaining('3 tentatives'), findsOneWidget);
    expect(find.textContaining('délai 30 s'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Modifier la decklist'), findsOneWidget);
    expect(_isEnabled(tester, find.text('Forger')), isTrue);

    await _pumpState(
      tester,
      _idle.copyWith(
        phase: ForgePhase.failed,
        input: const PastedDecklist('a\nb\nc\nd\ne\nf'),
        failure: const NoCardRecognized(lineCount: 6),
      ),
    );
    expect(find.text('Aucune carte reconnue'), findsOneWidget);
    expect(find.textContaining('Aucune des 6 lignes lues'), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
    expect(find.text('Modifier la decklist'), findsOneWidget);
  });

  testWidgets(
    'FT-057 AC-6 - The Impression group writes and opens a calibration sheet',
    (tester) async {
      await setWindow(tester);
      final h = ForgeHarness();
      final cubit = h.build();
      await cubit.start();
      await tester.pumpWidget(_app(cubit));
      await tester.pump();
      await tester.tap(find.text('Réglages…'));
      await tester.pumpAndSettle();

      final button = find.byKey(ForgeKeys.calibrationButton);
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      verify(
        () => h.pdfWriter.write(
          pdfPath: '/out/proxyforge-calibrage.pdf',
          plan: any(named: 'plan'),
          onProgress: any(named: 'onProgress'),
        ),
      ).called(1);
      verify(() => h.revealer.open('/out/proxyforge-calibrage.pdf')).called(1);
      expect(cubit.state.calibration, isA<CalibrationReady>());
      expect(
        find.text('Planche écrite : proxyforge-calibrage.pdf'),
        findsOneWidget,
      );
    },
  );

  testWidgets('AC-6 - Settings panel opens, previews the suffix live, closes', (
    tester,
  ) async {
    await setWindow(tester);
    final h = ForgeHarness();
    final cubit = h.build();
    await cubit.start();
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.text('SORTIE'), findsNothing);
    await tester.tap(find.text('Réglages…'));
    await tester.pumpAndSettle();

    // Réglages v2 (FT-032, refs/reglages-v2) : panneau 480, onglet Deck.
    expect(tester.getSize(find.byType(SettingsPanel)).width, 480);
    // FT-053 : sans rien régler, la sortie sélectionnée est le PDF seul.
    expect(
      tester
          .widget<ForgeSegmented<OutputKind>>(
            find.byType(ForgeSegmented<OutputKind>),
          )
          .selected,
      OutputKind.pdf,
    );
    for (final copy in [
      'Réglages',
      'Deck',
      'Installation',
      'SORTIE',
      "ZIP d'images",
      'PDF imprimable',
      'Le ZIP réunit une image par exemplaire ; le PDF s’imprime à 100 % sans '
          'autre outil.',
      'IMPRESSION',
      'Papier',
      'A3',
      'Fond perdu',
      'Découpe',
      'Massicot',
      'Presse',
      'Silhouette',
      '0',
      '1',
      '2',
      '3 mm',
      '2 × (3 × 3) → 18 cartes par feuille · paysage',
      'Recto-verso',
      'Désactivé',
      'Bord long',
      'court',
      'Traits de coupe',
      'Recto',
      'Traits aux cartes',
      'Droits',
      'Arrondis',
      'Bord long : retournement par le haut (calendrier), versos en miroir '
          'haut/bas · Recto : on découpe côté image.'
          ' · Repères d’angle au recto.',
      'Planche de calibrage',
      'Feuille d’essai recto-verso, sans carte : à imprimer pour caler la '
          'machine.',
      'DOS DE CARTE',
      'Aucune',
      'Classique',
      'Classique uni',
      'Proxy',
      'Personnalisée…',
      'Aucune — les cartes à verso partent dans un second PDF, recto-verso.',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    // « Les deux » : segment de Sortie (ZIP + PDF) seulement (FT-081 : plus
    // de traits au verso).
    expect(find.text('Les deux'), findsOneWidget);
    expect(find.text('Verso'), findsNothing);
    // « Aucun » : Traits de coupe et Traits aux cartes (FT-059).
    expect(find.text('Aucun'), findsNWidgets(2));
    for (final copy in [
      'FORMAT DE LA FACE ARRIÈRE',
      'CACHE',
      'UPSCAYL',
      'DOSSIER DE SORTIE',
      'Image de dos',
      'Choisir…',
    ]) {
      expect(find.text(copy), findsNothing, reason: copy);
    }

    await tester.tap(
      find.byKey(ForgeKeys.settingsTab(SettingsTab.installation)),
    );
    await tester.pumpAndSettle();
    for (final copy in [
      'DOSSIER DE SORTIE',
      '/out',
      'Modifier…',
      // FT-033 : moteur intégré, seule source.
      'MOTEUR D’UPSCALE',
      'Détecté automatiquement',
      'Intégré à l’application',
      // FT-043 : réglage persistant, indépendant du statut du moteur.
      'Ne pas upscaler',
      'Les cartes sont utilisées telles quelles, sans passer par le moteur '
          'd’upscale.',
      'CACHE',
      '~/Library/Caches/proxyforge',
      '1,3\u00a0Go · 412 images',
      'Vider le cache',
      'FORMAT DE LA FACE ARRIÈRE',
      'Suffixe',
      'Kambal, Profiteering Mayor [2] (back).png',
      'Convention de nommage du verso non confirmée.',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    // Plus de détection d'Upscayl (FT-033).
    expect(find.text('Choisir manuellement…'), findsNothing);
    expect(find.text('UPSCAYL'), findsNothing);
    expect(find.text('SORTIE'), findsNothing);
    expect(find.text('Aperçu'), findsNothing, reason: 'libellé retiré en v2');

    await tester.enterText(find.byKey(ForgeKeys.suffixField), '_back');
    await tester.pump();
    expect(
      find.text('Kambal, Profiteering Mayor [2]_back.png'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(ForgeKeys.settingsClose));
    await tester.pumpAndSettle();
    expect(find.text('FORMAT DE LA FACE ARRIÈRE'), findsNothing);
    expect(find.text('Deck'), findsNothing);
  });

  group('Réglages d\'impression (FT-012)', () {
    Future<ForgeCubit> openSettings(WidgetTester tester, ForgeHarness h) async {
      await setWindow(tester);
      final cubit = h.build();
      await cubit.start();
      await tester.pumpWidget(_app(cubit));
      await tester.pump();
      await tester.tap(find.text('Réglages…'));
      await tester.pumpAndSettle();
      return cubit;
    }

    double opacityOf(WidgetTester tester, String text) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    testWidgets('AC-1 - The indication follows paper and bleed', (
      tester,
    ) async {
      final h = ForgeHarness();
      final cubit = await openSettings(tester, h);

      await tester.tap(find.byKey(ForgeKeys.segment(Bleed.mm3)));
      await tester.pump();
      expect(cubit.state.settings.print.bleed, Bleed.mm3);
      expect(
        find.text('2 × (4 × 2) → 16 cartes par feuille · portrait'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(ForgeKeys.paperMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A4').last);
      await tester.pumpAndSettle();
      expect(cubit.state.settings.print.paper, PaperSize.a4);
      expect(
        find.text('4 × 2 → 8 cartes par feuille · paysage'),
        findsOneWidget,
      );
    });

    testWidgets('FT-058 AC-6 - Presse updates the grid indication', (
      tester,
    ) async {
      final h = ForgeHarness();
      final cubit = await openSettings(tester, h);

      expect(
        find.byTooltip('Grille serrée. Pour couper au massicot.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.segment(CutLayout.press)));
      await tester.pump();
      expect(cubit.state.settings.print.cutLayout, CutLayout.press);
      expect(
        find.text('2 × (4 × 2) → 16 cartes par feuille · portrait'),
        findsOneWidget,
      );
    });

    group('FT-081 AC-8 - Découpe Silhouette', () {
      bool greyed(WidgetTester tester, Object value) => find
          .ancestor(
            of: find.byKey(ForgeKeys.segment(value)),
            matching: find.byType(IgnorePointer),
          )
          .evaluate()
          .any((e) => (e.widget as IgnorePointer).ignoring);

      Future<void> tapSegment(WidgetTester tester, Object value) async {
        await tester.ensureVisible(find.byKey(ForgeKeys.segment(value)));
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.segment(value)));
        await tester.pump();
      }

      testWidgets('Silhouette greys the mark rows and names the template', (
        tester,
      ) async {
        final h = ForgeHarness();
        final cubit = await openSettings(tester, h);

        expect(
          find.byTooltip(
            'Repères Silhouette, 4 × 2 par A4 ou Letter. La machine découpe '
            'avec le gabarit SCM.',
          ),
          findsOneWidget,
        );
        expect(find.text(silhouetteTemplatesNote), findsNothing);
        await tapSegment(tester, CutLayout.silhouette);
        expect(cubit.state.settings.print.cutLayout, CutLayout.silhouette);
        expect(cubit.state.settings.print.paper, PaperSize.a3);
        expect(
          find.text('2 × (4 × 2) → 16 cartes par feuille · portrait'),
          findsOneWidget,
        );
        for (final value in <Object>[
          Bleed.mm1,
          CutMarks.front,
          CardMarks.straight,
        ]) {
          expect(greyed(tester, value), isTrue, reason: '$value');
        }
        expect(greyed(tester, Duplex.longEdge), isFalse);
        expect(
          find.text(
            'Bord long : retournement par le côté (livre), versos en miroir '
            'gauche/droite · Silhouette : repères au recto, gabarit '
            'a4-standard-v5.studio3 (Silhouette Card Maker), machine '
            '« Cameo 5 » dans Studio.',
          ),
          findsOneWidget,
        );
        expect(find.text(silhouetteTemplatesNote), findsOneWidget);
      });

      testWidgets('Back to Massicot restores the rows and their values', (
        tester,
      ) async {
        final h = ForgeHarness();
        final cubit = await openSettings(tester, h);

        await tapSegment(tester, Bleed.mm2);
        await tapSegment(tester, CutLayout.silhouette);
        expect(cubit.state.settings.print.bleed, Bleed.mm2);
        await tapSegment(tester, CutLayout.guillotine);
        expect(cubit.state.settings.print.bleed, Bleed.mm2);
        expect(
          tester
              .widget<ForgeSegmented<Bleed>>(find.byType(ForgeSegmented<Bleed>))
              .selected,
          Bleed.mm2,
        );
        expect(greyed(tester, Bleed.mm1), isFalse);
        expect(greyed(tester, CutMarks.front), isFalse);
        expect(find.text(silhouetteTemplatesNote), findsNothing);
      });
    });

    testWidgets(
      'FT-059 AC-5 - Traits aux cartes: Arrondis, greyed without cut marks',
      (tester) async {
        final h = ForgeHarness();
        final cubit = await openSettings(tester, h);

        // FT-079 : « Langue des cartes » ouvre l'onglet Deck.
        await tester.ensureVisible(
          find.byKey(ForgeKeys.segment(CardMarks.rounded)),
        );
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.segment(CardMarks.rounded)));
        await tester.pump();
        expect(cubit.state.settings.print.cardMarks, CardMarks.rounded);

        bool greyed() => find
            .ancestor(
              of: find.byKey(ForgeKeys.segment(CardMarks.rounded)),
              matching: find.byType(IgnorePointer),
            )
            .evaluate()
            .any((e) => (e.widget as IgnorePointer).ignoring);
        expect(greyed(), isFalse);
        // FT-079 : « Langue des cartes » ouvre l'onglet Deck.
        await tester.ensureVisible(
          find.byKey(ForgeKeys.segment(CutMarks.none)),
        );
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.segment(CutMarks.none)));
        await tester.pump();
        expect(greyed(), isTrue);
      },
    );

    testWidgets('AC-1 - Duplex off greys the back image row (artboard A2)', (
      tester,
    ) async {
      final h = ForgeHarness();
      final cubit = await openSettings(tester, h);

      // FT-091 : le bouton principal désactivé, derrière le panneau, porte
      // son opacité `.dis` ; seul le panneau compte ici.
      expect(
        find.descendant(
          of: find.byType(SettingsPanel),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
      // FT-079 : « Langue des cartes » ouvre l'onglet Deck.
      await tester.ensureVisible(find.byKey(ForgeKeys.segment(Duplex.off)));
      await tester.pump();
      await tester.tap(find.byKey(ForgeKeys.segment(Duplex.off)));
      await tester.pump();

      expect(cubit.state.settings.print.duplex, Duplex.off);
      expect(
        find.text('Sans recto-verso, aucun verso n’est imprimé.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Aucune — les cartes à verso partent dans un second PDF, recto-verso.',
        ),
        findsNothing,
      );
      expect(opacityOf(tester, 'DOS DE CARTE'), 0.45);
    });

    testWidgets('AC-1 - ZIP only greys the whole Impression section', (
      tester,
    ) async {
      final h = ForgeHarness();
      final cubit = await openSettings(tester, h);

      await tester.tap(find.byKey(ForgeKeys.segment(OutputKind.zip)));
      await tester.pump();

      expect(cubit.state.settings.output, OutputKind.zip);
      expect(opacityOf(tester, 'IMPRESSION'), 0.45);
      expect(opacityOf(tester, 'DOS DE CARTE'), 0.45);
      expect(
        find.text('Sans PDF, les réglages d’impression ne s’appliquent pas.'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(ForgeKeys.segment(Bleed.mm2)),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(cubit.state.settings.print.bleed, Bleed.mm1, reason: 'inerte');

      await tester.tap(find.byKey(ForgeKeys.segment(OutputKind.pdf)));
      await tester.pump();
      // FT-091 : le bouton principal désactivé, derrière le panneau, porte
      // son opacité `.dis` ; seul le panneau compte ici.
      expect(
        find.descendant(
          of: find.byType(SettingsPanel),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
      expect(
        find.text('×2 · upscayl-standard-4x · PDF'),
        findsNothing,
        reason: 'le résumé n\'apparaît qu\'en run',
      );
    });

    testWidgets(
      'AC-1 - A chosen back image shows its name and can be cleared',
      (tester) async {
        final h = ForgeHarness();
        when(() => h.pathPicker.pickImage())
            .thenAnswer((_) async => '/img/dos-magic.jpg');
        final cubit = await openSettings(tester, h);

        await tester.ensureVisible(find.byKey(ForgeKeys.backImageButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ForgeKeys.backImageButton));
        await tester.pumpAndSettle();

        expect(cubit.state.settings.print.backImagePath, '/img/dos-magic.jpg');
        expect(find.text('dos-magic.jpg'), findsOneWidget);
        expect(find.text('Personnalisée'), findsOneWidget);
        expect(find.text('Personnalisée…'), findsNothing);
        expect(
          find.text(
            'Aucune — les cartes à verso partent dans un second PDF, recto-verso.',
          ),
          findsNothing,
          reason: 'aucune note pour une image personnalisée',
        );

        // La ligne du fichier est en bas du panneau : la faire défiler.
        await tester.ensureVisible(find.byKey(ForgeKeys.backImageClear));
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.backImageClear));
        await tester.pump();
        expect(cubit.state.settings.print.backImagePath, isNull);
        expect(find.text('Personnalisée…'), findsOneWidget);
      },
    );

    testWidgets('FT-032 AC-3 - Built-in back presets in the Dos de carte row', (
      tester,
    ) async {
      final h = ForgeHarness();
      final cubit = await openSettings(tester, h);

      for (final p in BackPreset.values) {
        expect(find.byKey(ForgeKeys.backPreset(p)), findsOneWidget);
      }
      await tester.ensureVisible(
        find.byKey(ForgeKeys.backPreset(BackPreset.proxy)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.backPreset(BackPreset.proxy)));
      await tester.pumpAndSettle();
      expect(cubit.state.settings.print.backPreset, BackPreset.proxy);
      expect(
        cubit.state.settings.print.backImagePath,
        '/cache/backs/proxy.jpg',
      );
      expect(find.text('Dos Proxy sur tous les versos vides.'), findsOneWidget);
      expect(
        find.text(
          'Aucune — les cartes à verso partent dans un second PDF, recto-verso.',
        ),
        findsNothing,
      );

      await tester.ensureVisible(find.byKey(ForgeKeys.backNone));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.backNone));
      await tester.pump();
      expect(cubit.state.settings.print.backPreset, isNull);
      expect(cubit.state.settings.print.backImagePath, isNull);
      expect(
        find.text(
          'Aucune — les cartes à verso partent dans un second PDF, recto-verso.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'FT-043 AC-4 - Skip-upscale checkbox toggles the setting, engine ready',
      (tester) async {
        final h = ForgeHarness();
        final cubit = await openSettings(tester, h);
        await tester.tap(
          find.byKey(ForgeKeys.settingsTab(SettingsTab.installation)),
        );
        await tester.pumpAndSettle();
        expect(cubit.state.engine, readyEngine);
        expect(cubit.state.settings.skipUpscale, isFalse);

        await tester.tap(find.byKey(ForgeKeys.settingsSkipUpscale));
        await tester.pump();
        expect(cubit.state.settings.skipUpscale, isTrue);

        await tester.tap(find.byKey(ForgeKeys.settingsSkipUpscale));
        await tester.pump();
        expect(cubit.state.settings.skipUpscale, isFalse);
      },
    );

    testWidgets(
      'FT-043 AC-4 - Skip-upscale checkbox is available when the engine is '
      'unavailable too',
      (tester) async {
        final h = ForgeHarness(engine: const EngineUnavailable());
        final cubit = await openSettings(tester, h);
        await tester.tap(
          find.byKey(ForgeKeys.settingsTab(SettingsTab.installation)),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(ForgeKeys.settingsSkipUpscale));
        await tester.pump();
        expect(cubit.state.settings.skipUpscale, isTrue);
      },
    );
  });

  testWidgets('AC-6 - Réglages… is disabled while running', (tester) async {
    await setWindow(tester);
    await _pumpState(tester, _running);
    expect(find.text('Réglages…'), findsNothing);
  });

  testWidgets('AC-7 - Theme tokens', (tester) async {
    // FT-091 : identité Forge (FT-038 violet abandonné).
    final light = forgeTheme(Brightness.light).extension<ForgeColors>()!;
    expect(light.bg, const Color(0xFFE9E3D8));
    expect(light.pr, const Color(0xFFFF8C1A));
    expect(light.prt, const Color(0xFFA8480A));
    expect(light.fg3, const Color(0xFF5C5347));
    expect(light.ok, const Color(0xFF276D44));
    expect(light.er, const Color(0xFFC0262D));

    final dark = forgeTheme(Brightness.dark).extension<ForgeColors>()!;
    expect(dark.bg, const Color(0xFF0E0D0B));
    expect(dark.sf, const Color(0xFF191714));
    expect(dark.prt, const Color(0xFFFF9A33));
    expect(dark.fg1, const Color(0xFFF3EEE4));
    expect(dark.ok, const Color(0xFF6FCF8E));
    expect(dark.wa, const Color(0xFFF5C451));

    expect(
      forgeTheme(Brightness.light).textTheme.bodyMedium?.fontFamily,
      'Archivo',
    );
    expect(forgeMonoFamily, 'Martian Mono');
  });

  testWidgets('AC-8 (FT-006) - Upscale skipped copy by reason', (tester) async {
    await setWindow(tester);
    final cases = {
      UpscaleSkipReason.failed:
          'le moteur d’upscale a échoué, le ZIP contient les images brutes',
      UpscaleSkipReason.notInstalled:
          'Moteur d’upscale indisponible, le ZIP contient les images brutes',
      // FT-043 : raison distincte quand le skip vient d'un choix utilisateur.
      UpscaleSkipReason.skippedByUser:
          'Upscale désactivé dans les réglages, le ZIP contient les images '
          'brutes',
    };
    for (final MapEntry(key: reason, value: copy) in cases.entries) {
      await _pumpState(
        tester,
        _done.copyWith(warnings: ForgeWarnings(upscaleSkipped: reason)),
      );
      expect(find.text('Upscale ignoré'), findsOneWidget, reason: '$reason');
      expect(find.textContaining(copy), findsOneWidget, reason: '$reason');
      expect(
        find.text('(1)'),
        findsOneWidget,
        reason: '$reason counts as one warning',
      );
    }
  });

  testWidgets('AC-8 (FT-006) - Output write failure card', (tester) async {
    await setWindow(tester);
    await _pumpState(
      tester,
      _idle.copyWith(
        phase: ForgePhase.failed,
        input: const PastedDecklist('1 Sol Ring (C21) 263'),
        failure: const OutputWriteFailed(
          path: '/out/deck.zip',
          reason: 'Disk full',
        ),
      ),
    );

    expect(find.text('Écriture impossible'), findsOneWidget);
    expect(find.textContaining('/out/deck.zip'), findsOneWidget);
    expect(find.textContaining('Disk full'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  group('Aperçu (FT-009)', () {
    final thumb = Uri.parse('https://c/normal/x.jpg');
    PreviewCard card(
      String key,
      String name, {
      String? original,
      int qty = 1,
      bool dfc = false,
      String? oracle = 'O',
    }) {
      final parts = key.split('-');
      return PreviewCard(
        key: CardKey(key),
        originalKey: CardKey(original ?? key),
        name: name,
        set: parts[0],
        number: parts.sublist(1).join('-'),
        qty: qty,
        dfc: dfc,
        thumbnailUrl: thumb,
        oracleId: oracle,
      );
    }

    List<Printing> nadier() => [
      for (final c
          in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
        Printing.fromJson((c as Map).cast<String, Object?>())!,
    ];
    final cards = [
      card('cmm-641', 'Lightning Bolt', original: '2ed-162', qty: 4),
      // FT-065 : deux cartes différentes n'ont jamais le même `oracle_id`
      // (sinon elles forment une carte répartie).
      card(
        'isd-51',
        'Delver of Secrets // Insectile Aberration',
        dfc: true,
        oracle: 'O-delver',
      ),
      card('otj-211', 'Kambal, Profiteering Mayor', oracle: null),
    ];
    final preview = PreviewState(
      summary: const RunSummary(lineCount: 68, cardCount: 71),
      cards: cards,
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
      ),
    );
    ForgeState previewState([PreviewState? p]) => _idle.copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: p ?? preview,
    );

    testWidgets('AC-1 - Repos shows the preview button next to Forger', (
      tester,
    ) async {
      await setWindow(tester);
      await _pumpState(tester, _idle);
      // FT-092 : le bouton nomme l'action, « Changer les artworks ».
      expect(find.text('Changer les artworks'), findsOneWidget);
      expect(_isEnabled(tester, find.text('Changer les artworks')), isFalse);

      await _pumpState(
        tester,
        _idle.copyWith(input: const PastedDecklist('1 Sol Ring (C21) 263')),
      );
      expect(_isEnabled(tester, find.text('Changer les artworks')), isTrue);

      await _pumpState(tester, _running);
      expect(find.text('Changer les artworks'), findsNothing);
    });

    testWidgets('AC-2 - Grid copy', (tester) async {
      await setWindow(tester);
      await _pumpState(tester, previewState());

      for (final copy in [
        'deck-test.txt',
        '— 68 lignes, 71 cartes',
        'Lightning Bolt',
        'CMM 641',
        '×4',
        'Delver of Secrets // Insectile Aberration',
        'ISD 51',
        'Kambal, Profiteering Mayor',
        'OTJ 211',
        '1 carte modifiée',
        'Retour',
        'Forger',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.byType(DfcBadge), findsOneWidget);
      expect(find.byType(ModifiedDot), findsOneWidget);
      expect(find.byType(CardTile), findsNWidgets(3));
      expect(find.text('Réglages…'), findsNothing);
      expect(
        find.byTooltip("Pas d'autres impressions connues"),
        findsOneWidget,
      );
    });

    testWidgets('AC-2 - Loading shows skeletons', (tester) async {
      await setWindow(tester);
      await _pumpState(
        tester,
        previewState(
          PreviewState(
            summary: const RunSummary(lineCount: 3, cardCount: 3),
            loading: true,
            skeletonCount: 3,
          ),
        ),
      );

      expect(find.byType(SkeletonTile), findsNWidgets(3));
      expect(find.byType(CardTile), findsNothing);
      expect(find.text('Forger'), findsOneWidget);
    });

    testWidgets('AC-7 - Warnings bar summary, expand, plural, hidden', (
      tester,
    ) async {
      await setWindow(tester);
      await _pumpState(tester, previewState());
      expect(find.text('Avertissements'), findsOneWidget);
      expect(find.text('(3)'), findsOneWidget);
      expect(
        find.text('— 2 lignes non reconnues, 1 introuvable'),
        findsOneWidget,
      );
      expect(find.text('Lignes non reconnues'), findsNothing);

      await tester.tap(find.text('Avertissements'));
      await tester.pump();
      expect(find.text('Lignes non reconnues'), findsOneWidget);
      expect(find.text('Deck'), findsOneWidget);

      await _pumpState(
        tester,
        previewState(
          preview.copyWith(
            warnings: const ForgeWarnings(
              unrecognized: [UnrecognizedLine(lineNumber: 1, raw: 'Deck')],
            ),
          ),
        ),
      );
      expect(find.text('— 1 ligne non reconnue'), findsOneWidget);

      await _pumpState(
        tester,
        previewState(preview.copyWith(warnings: const ForgeWarnings())),
      );
      expect(find.text('Avertissements'), findsNothing);
    });

    testWidgets('AC-3 - Panel states', (tester) async {
      await setWindow(tester);
      await _pumpState(
        tester,
        previewState(
          preview.copyWith(
            open: const CardKey('cmm-641'),
            printings: PrintingsLoad.loading,
          ),
        ),
      );
      expect(find.text('Chargement des impressions…'), findsOneWidget);
      expect(find.byType(SkeletonTile), findsNWidgets(4));

      await _pumpState(
        tester,
        previewState(
          preview.copyWith(
            cards: [
              card('cmr-136', "Nadier's Nightblade"),
              ...cards.sublist(1),
            ],
            open: const CardKey('cmr-136'),
            printings: PrintingsLoad.ready,
            catalogs: {'O': nadier()},
          ),
        ),
      );
      for (final copy in [
        '6 impressions',
        'PLST BLC-184',
        'BLC 184',
        'MH3 275',
        'CMM 175',
        'Randy Vargas',
        'Douglas Shuler',
        'Cadre inversé',
        'Sélectionnée',
      ]) {
        expect(find.text(copy), findsAtLeastNWidgets(1), reason: copy);
      }
      // PLST BLC-184 sort le 2026-11-09 (fixture réelle) : le tableau du
      // prompt de maquette disait 2024 — c'est la donnée qui fait foi.
      expect(find.text('2024'), findsNWidgets(2));
      expect(find.text('2026'), findsOneWidget);
      expect(find.text('2020'), findsOneWidget);
      expect(find.text('Sélectionnée'), findsOneWidget);
      expect(
        find.text('CMR 136'),
        findsNWidgets(2),
        reason: 'tuile de grille + tuile d\'impression',
      );

      await _pumpState(
        tester,
        previewState(
          preview.copyWith(
            open: const CardKey('cmm-641'),
            printings: PrintingsLoad.failed,
          ),
        ),
      );
      expect(find.text('Impressions indisponibles'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('AC-7 - Tokens', (tester) async {
      // FT-091 : infobulle en inverse (--inv / --invfg), squelette inchangé.
      final light = forgeTheme(Brightness.light).extension<ForgeColors>()!;
      expect(light.tip, const Color(0xFF14110D));
      expect(light.tipFg, const Color(0xFFF3EEE4));
      expect(light.shim, const Color(0x8CFFFFFF));
      final dark = forgeTheme(Brightness.dark).extension<ForgeColors>()!;
      expect(dark.tip, const Color(0xFFF3EEE4));
      expect(dark.tipFg, const Color(0xFF14110D));
      expect(dark.shim, const Color(0x24FFFFFF));
    });
  });

  group('Section Jetons (FT-022 temps 2, maquette refs/jetons)', () {
    final thumb = Uri.parse('https://c/normal/x.jpg');
    PreviewToken token(
      String key,
      String name, {
      int qty = 1,
      bool enabled = true,
      CardKind kind = CardKind.token,
      bool dfc = false,
      Set<CardKey> creators = const {},
    }) {
      final parts = key.split('-');
      return PreviewToken(
        card: PreviewCard(
          key: CardKey(key),
          originalKey: CardKey(key),
          name: name,
          set: parts[0],
          number: parts.sublist(1).join('-'),
          qty: qty,
          dfc: dfc,
          thumbnailUrl: thumb,
          oracleId: 'O-$key',
        ),
        kind: kind,
        enabled: enabled,
        creators: creators,
      );
    }

    const t = CardKey('tafr-15');
    const f = CardKey('tsoc-27');
    final tokens = [
      token('tafr-15', 'Treasure', qty: 3, creators: {const CardKey('a')}),
      token('tmkc-3', 'Soldier', qty: 2, creators: {const CardKey('b')}),
      token('tsoc-27', 'Food', creators: {const CardKey('c')}),
      token('tcmm-80', "Elspeth, Sun's Champion Emblem", kind: CardKind.emblem),
      token('tafr-20', 'Dungeon of the Mad Mage', kind: CardKind.dungeon),
      // Données de la maquette : The Ring porte l'étiquette « Aide ».
      token('tltr-H13', 'The Ring', kind: CardKind.helper, dfc: true),
    ];
    final preview = PreviewState(
      summary: const RunSummary(lineCount: 68, cardCount: 71),
      cards: [
        PreviewCard(
          key: const CardKey('2ed-162'),
          originalKey: const CardKey('2ed-162'),
          name: 'Lightning Bolt',
          set: '2ed',
          number: '162',
          qty: 4,
          dfc: false,
          thumbnailUrl: thumb,
          oracleId: 'O',
        ),
      ],
      tokens: tokens,
    );
    ForgeState state(PreviewState p) => _idle.copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: p,
    );

    Future<MockForgeCubit> pump(WidgetTester tester, PreviewState p) async {
      await setWindow(tester);
      registerFallbackValue(const CardKey('x'));
      registerFallbackValue(
        const TokenPairing(front: CardKey('x'), back: null, qty: 1),
      );
      final cubit = await _pumpState(tester, state(p));
      when(() => cubit.openCard(any())).thenAnswer((_) async {});
      return cubit;
    }

    testWidgets('AC-9 / AC-10 - Recto-verso section copy (A1)', (tester) async {
      await pump(tester, preview);
      expect(
        preview.tokenPairings.map((x) => (x.front.value, x.back?.value, x.qty)),
        [
          ('tafr-15', 'tmkc-3', 2),
          ('tafr-15', 'tsoc-27', 1),
          ('tcmm-80', null, 1),
          ('tafr-20', null, 1),
          ('tltr-H13', null, 1),
        ],
      );
      for (final copy in [
        '— 68 lignes, 71 cartes · 9 jetons',
        'Jetons',
        '9 jetons · 3 cartes recto-verso',
        'Simple face',
        'Recto-verso',
        'Tout cocher',
        'Tout décocher',
        'TAFR 15 · TMKC 3',
        'TAFR 15 · TSOC 27',
        'Food',
        "Elspeth, Sun's Champion Emblem",
        'Emblème',
        'Donjon',
        'Aide',
        'Déjà recto-verso',
        'TLTR H13',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.text('Treasure'), findsNWidgets(2));
      expect(find.text('Soldier'), findsOneWidget, reason: 'verso name only');
      expect(find.text('Changer le dos'), findsNWidgets(2));
      expect(
        find.text('Ajouter un dos'),
        findsNWidgets(2),
        reason: 'emblem + dungeon',
      );
      expect(find.byType(TokenTile), findsNWidgets(5));
      expect(find.text('2'), findsOneWidget, reason: 'pair counter');
      expect(find.byType(DfcBadge), findsOneWidget, reason: 'The Ring');
    });

    testWidgets('AC-10 - No tokens, no section; loading shows Détection…', (
      tester,
    ) async {
      await pump(tester, preview.copyWith(tokens: const []));
      expect(find.text('Jetons'), findsNothing);
      expect(find.byType(TokenSection), findsNothing);
      expect(find.text('— 68 lignes, 71 cartes'), findsOneWidget);

      await pump(
        tester,
        preview.copyWith(tokens: const [], tokensLoading: true),
      );
      expect(find.text('Jetons'), findsOneWidget);
      expect(find.text('Détection…'), findsOneWidget);
      expect(find.byType(SkeletonTile), findsNWidgets(2));
    });

    testWidgets('AC-11 - Simple face mode (C)', (tester) async {
      await pump(tester, preview.copyWith(tokenDuplex: false));
      expect(find.text('9 jetons'), findsOneWidget);
      expect(find.text('Changer le dos'), findsNothing);
      expect(find.text('Ajouter un dos'), findsNothing);
      expect(find.text('Déjà recto-verso'), findsNothing);
      expect(find.byType(TokenTile), findsNWidgets(6));
      expect(find.text('TAFR 15'), findsOneWidget);
      expect(find.text('3'), findsOneWidget, reason: 'Treasure ×3');
      expect(
        find
            .byType(TokenTile)
            .evaluate()
            .where((e) => (e.widget as TokenTile).back != null),
        isEmpty,
      );
    });

    testWidgets('AC-12 - Gestures reach the cubit', (tester) async {
      final cubit = await pump(tester, preview);
      final pair = preview.tokenPairings.first;

      await tester.tap(find.byKey(ForgeKeys.segment(TokenMode.single)));
      verify(() => cubit.setTokenDuplex(false)).called(1);
      await tester.tap(find.byKey(ForgeKeys.tokenUncheckAll));
      verify(() => cubit.setAllTokens(false)).called(1);
      await tester.tap(find.byKey(ForgeKeys.tokenCheckAll));
      verify(() => cubit.setAllTokens(true)).called(1);

      final tile = ForgeKeys.tokenTile(pair.front, pair.back);
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(tile)));
      verify(() => cubit.toggleTile(pair)).called(1);
      await tester.tap(find.byKey(ForgeKeys.tokenPlus(tile)));
      verify(() => cubit.setPairQty(pair, 3)).called(1);
      await tester.tap(find.byKey(ForgeKeys.tokenMinus(tile)));
      verify(() => cubit.setPairQty(pair, 1)).called(1);
      // Le lien est sous la tuile, sous le pli : le faire défiler d'abord.
      await tester.ensureVisible(find.byKey(ForgeKeys.tokenBackAction(tile)));
      await tester.pump();
      await tester.tap(find.byKey(ForgeKeys.tokenBackAction(tile)));
      verify(() => cubit.openBackPicker(t)).called(1);
      await tester.ensureVisible(find.byKey(ForgeKeys.tokenImage(tile)));
      await tester.pump();
      await tester.tap(find.byKey(ForgeKeys.tokenImage(tile)));
      verify(() => cubit.openCard(t)).called(1);

      // Une tuile décochée : sa case rappelle toggleToken.
      final off = preview.copyWith(
        tokens: [
          for (final x in tokens) x.key == f ? x.copyWith(enabled: false) : x,
        ],
      );
      final cubit2 = await pump(tester, off);
      final soloTile = ForgeKeys.tokenTile(f, null);
      expect(
        find.byKey(ForgeKeys.tokenMinus(soloTile)),
        findsNothing,
        reason: 'no counter when unchecked',
      );
      await tester.ensureVisible(find.byKey(ForgeKeys.tokenCheckbox(soloTile)));
      await tester.pump();
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(soloTile)));
      verify(() => cubit2.toggleToken(f)).called(1);
    });

    testWidgets(
      'FT-025 AC-1/AC-2 - Flipping a pair tile swaps faces and targets',
      (tester) async {
        final cubit = await pump(tester, preview);
        final pair = preview.tokenPairings.first;
        final tile = ForgeKeys.tokenTile(pair.front, pair.back);

        // Repos : recto en grand, le dos en ligne 2.
        final firstName = find.descendant(
          of: find.byKey(ValueKey('token-$tile')),
          matching: find.text('Treasure'),
        );
        expect(firstName, findsOneWidget);
        await tester.tap(find.byKey(ForgeKeys.tokenImage(tile)));
        verify(() => cubit.openCard(t)).called(1);

        await tester.ensureVisible(find.byKey(ForgeKeys.tokenFlip(tile)));
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.tokenFlip(tile)));
        await tester.pump();
        final tileFinder = find.byKey(ValueKey('token-$tile'));
        final soldier = tester.getTopLeft(
          find.descendant(of: tileFinder, matching: find.text('Soldier')),
        );
        final treasure = tester.getTopLeft(
          find.descendant(of: tileFinder, matching: find.text('Treasure')),
        );
        expect(
          soldier.dy,
          lessThan(treasure.dy),
          reason: 'le dos passe en tête',
        );
        expect(
          find.text('TAFR 15 · TMKC 3'),
          findsOneWidget,
          reason: 'codes inchangés',
        );
        await tester.tap(find.byKey(ForgeKeys.tokenImage(tile)));
        verify(() => cubit.openCard(const CardKey('tmkc-3'))).called(1);
        await tester.tap(find.byKey(ForgeKeys.tokenBackAction(tile)));
        verify(() => cubit.openBackPicker(t)).called(1);

        await tester.tap(find.byKey(ForgeKeys.tokenFlip(tile)));
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.tokenImage(tile)));
        verify(() => cubit.openCard(t)).called(1);

        // Tuile seule : pas de retournement.
        final solo = ForgeKeys.tokenTile(const CardKey('tcmm-80'), null);
        expect(find.byKey(ForgeKeys.tokenFlip(solo)), findsNothing);
      },
    );

    testWidgets('FT-029 AC-1 - Larger hit areas for checkbox, minus and plus', (
      tester,
    ) async {
      final cubit = await pump(tester, preview);
      final pair = preview.tokenPairings.first;
      final tile = ForgeKeys.tokenTile(pair.front, pair.back);
      final image = find.byKey(ForgeKeys.tokenImage(tile));
      final rect = tester.getRect(image);

      expect(
        tester.getSize(find.byKey(ForgeKeys.tokenCheckbox(tile))).width,
        greaterThanOrEqualTo(32),
      );
      expect(
        tester.getSize(find.byKey(ForgeKeys.tokenCheckbox(tile))).height,
        greaterThanOrEqualTo(32),
      );
      for (final k in [ForgeKeys.tokenMinus(tile), ForgeKeys.tokenPlus(tile)]) {
        final size = tester.getSize(find.byKey(k));
        expect(size.width, greaterThanOrEqualTo(28), reason: '$k');
        expect(size.height, greaterThanOrEqualTo(36), reason: '$k');
      }

      await tester.tapAt(rect.topLeft + const Offset(1, 1));
      verify(() => cubit.toggleTile(pair)).called(1);
      await tester.tapAt(rect.topRight + const Offset(-1, 1));
      verify(() => cubit.setPairQty(pair, 3)).called(1);
      final minus = tester.getRect(find.byKey(ForgeKeys.tokenMinus(tile)));
      await tester.tapAt(Offset(minus.center.dx, minus.bottom - 1));
      verify(() => cubit.setPairQty(pair, 1)).called(1);
      await tester.tapAt(rect.center);
      verify(() => cubit.openCard(t)).called(1);
    });

    testWidgets('AC-13 - Back picker panel (B)', (tester) async {
      final cubit = await pump(tester, preview.copyWith(backPicker: t));
      expect(find.byType(BackPickerPanel), findsOneWidget);
      for (final copy in [
        'Au dos de Treasure',
        '× 2 cartes',
        'Aucun — simple face',
        'Sélectionné',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      // Bande : Soldier (dos actuel), Food (au dos de Treasure), Emblème, Donjon ; pas The Ring ni Treasure.
      expect(find.text('au dos de Treasure'), findsOneWidget);
      expect(find.text('TMKC 3'), findsOneWidget);
      // The Ring (double face) et le recto ouvert n'ont pas de tuile de dos ;
      // leurs tuiles de grille, derrière le panneau, restent.
      expect(
        find.byKey(ForgeKeys.backChoice(const CardKey('tltr-H13'))),
        findsNothing,
      );
      expect(find.byKey(ForgeKeys.backChoice(t)), findsNothing);
      expect(
        find.byKey(ForgeKeys.backChoice(const CardKey('tcmm-80'))),
        findsOneWidget,
      );

      await tester.tap(find.byKey(ForgeKeys.backChoice(f)));
      verify(() => cubit.setTokenBack(t, f)).called(1);
      await tester.tap(find.byKey(ForgeKeys.backPickerNone));
      verify(() => cubit.setTokenBack(t, null)).called(1);
      await tester.tap(find.byKey(ForgeKeys.backPickerClose));
      verify(() => cubit.closeBackPicker()).called(1);
    });
  });

  group('Échap ferme le panneau ouvert (FT-027)', () {
    final thumb = Uri.parse('https://c/normal/x.jpg');
    final card = PreviewCard(
      key: const CardKey('cmr-136'),
      originalKey: const CardKey('cmr-136'),
      name: "Nadier's Nightblade",
      set: 'cmr',
      number: '136',
      qty: 1,
      dfc: false,
      thumbnailUrl: thumb,
      oracleId: 'O',
    );
    final token = PreviewToken(
      card: PreviewCard(
        key: const CardKey('tafr-15'),
        originalKey: const CardKey('tafr-15'),
        name: 'Treasure',
        set: 'tafr',
        number: '15',
        qty: 1,
        dfc: false,
        thumbnailUrl: thumb,
        oracleId: 'O-t',
      ),
      kind: CardKind.token,
      enabled: true,
    );
    ForgeState previewState({
      CardKey? open,
      CardKey? backPicker,
      bool settings = false,
    }) => _idle.copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      settingsOpen: settings,
      preview: PreviewState(
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        cards: [card],
        tokens: [token],
        open: open,
        printings: open == null ? PrintingsLoad.idle : PrintingsLoad.loading,
        backPicker: backPicker,
      ),
    );

    Future<MockForgeCubit> pumpAndEscape(
      WidgetTester tester,
      ForgeState state,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(tester, state);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      return cubit;
    }

    testWidgets('AC-1 - Escape closes the printings panel', (tester) async {
      final cubit = await pumpAndEscape(
        tester,
        previewState(open: const CardKey('cmr-136')),
      );
      verify(() => cubit.closeCard()).called(1);
      verifyNever(() => cubit.closeBackPicker());
      verifyNever(() => cubit.closeSettings());
    });

    testWidgets('AC-1 - Escape closes the back picker', (tester) async {
      final cubit = await pumpAndEscape(
        tester,
        previewState(backPicker: const CardKey('tafr-15')),
      );
      verify(() => cubit.closeBackPicker()).called(1);
      verifyNever(() => cubit.closeCard());
    });

    testWidgets(
      'AC-1 - Escape closes Settings first, nothing when nothing is open',
      (tester) async {
        final cubit = await pumpAndEscape(
          tester,
          previewState(open: const CardKey('cmr-136'), settings: true),
        );
        verify(() => cubit.closeSettings()).called(1);
        verifyNever(() => cubit.closeCard());

        final idle = await pumpAndEscape(
          tester,
          _idle.copyWith(input: const PastedDecklist('1 Sol Ring (C21) 263')),
        );
        verifyNever(() => idle.closeSettings());
        verifyNever(() => idle.closeCard());
        verifyNever(() => idle.closeBackPicker());
      },
    );

    testWidgets('AC-1 - Escape works while the decklist field has focus', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(
        tester,
        _idle.copyWith(
          input: const PastedDecklist('1 Sol Ring (C21) 263'),
          settingsOpen: true,
        ),
      );
      await tester.pump();
      // Le champ est sous le voile des Réglages ; on lui donne le focus
      // programmatiquement pour vérifier la remontée du raccourci.
      final field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(ForgeKeys.decklistField),
          matching: find.byType(TextField),
        ),
      );
      field.focusNode?.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      verify(() => cubit.closeSettings()).called(1);
    });
  });

  group('Barre d\'avertissements stable (FT-028)', () {
    testWidgets(
      'AC-1 - The scroll area keeps its height with or without warnings',
      (tester) async {
        await setWindow(tester);
        final card = PreviewCard(
          key: const CardKey('cmr-136'),
          originalKey: const CardKey('cmr-136'),
          name: "Nadier's Nightblade",
          set: 'cmr',
          number: '136',
          qty: 1,
          dfc: false,
          thumbnailUrl: Uri.parse('https://c/normal/x.jpg'),
          oracleId: 'O',
        );
        ForgeState state(ForgeWarnings warnings) => _idle.copyWith(
          phase: ForgePhase.preview,
          input: const FileDecklist(name: 'deck-test.txt', text: '…'),
          preview: PreviewState(
            summary: const RunSummary(lineCount: 1, cardCount: 1),
            cards: [card],
            warnings: warnings,
          ),
        );

        await _pumpState(
          tester,
          state(
            const ForgeWarnings(
              sheetFill: SheetFill(
                cards: 1,
                perSheet: 18,
                sheets: 1,
                free: 17,
                paper: 'A3',
              ),
            ),
          ),
        );
        expect(find.byType(WarningsBar), findsOneWidget);
        final withBar = tester.getSize(
          find.byType(SingleChildScrollView).first,
        );
        final retourWith = tester.getTopLeft(find.text('Retour'));

        await _pumpState(tester, state(const ForgeWarnings()));
        expect(find.byType(WarningsBar), findsNothing);
        final without = tester.getSize(
          find.byType(SingleChildScrollView).first,
        );
        final retourWithout = tester.getTopLeft(find.text('Retour'));

        expect(without.height, withBar.height, reason: 'place réservée');
        expect(retourWithout, retourWith);
      },
    );
  });

  group('Répartition des exemplaires (FT-065)', () {
    PreviewCard plains(String key, int qty, {String original = 'otj-272'}) {
      final parts = key.split('-');
      return PreviewCard(
        key: CardKey(key),
        originalKey: CardKey(original),
        name: 'Plains',
        set: parts[0],
        number: parts[1],
        qty: qty,
        dfc: false,
        thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
        oracleId: 'OP',
      );
    }

    final sol = PreviewCard(
      key: const CardKey('c21-263'),
      originalKey: const CardKey('c21-263'),
      name: 'Sol Ring',
      set: 'c21',
      number: '263',
      qty: 1,
      dfc: false,
      thumbnailUrl: Uri.parse('https://c/normal/sol.jpg'),
      oracleId: 'OS',
    );
    Printing printing(String set, String number) => Printing(
      set: set,
      setName: set.toUpperCase(),
      number: number,
      lang: 'en',
      name: 'Plains',
      printedName: null,
      artist: 'A',
      frameEffects: const [],
      releasedAt: DateTime(2024),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
      layout: 'normal',
    );
    // Scryfall rend l'ordre de sortie croissant ; la bande l'inverse.
    final catalog = {
      'OP': [
        printing('otj', '272'),
        printing('otj', '277'),
        printing('blb', '262'),
        printing('dsk', '272'),
      ],
    };
    final split = [plains('otj-272', 5), plains('blb-262', 6), sol];

    ForgeState stateWith(PreviewState p) => _idle.copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: p,
    );
    PreviewState preview(List<PreviewCard> cards, {CardKey? open, int? n}) =>
        PreviewState(
          summary: const RunSummary(lineCount: 2, cardCount: 12),
          cards: cards,
          open: open,
          applyCount: n,
          catalogs: catalog,
          printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
        );

    testWidgets('AC-4 - A split card is one frame with one name', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(tester, stateWith(preview(split)));
      when(() => cubit.openCard(const CardKey('blb-262')))
          .thenAnswer((_) async {});

      expect(find.byKey(ForgeKeys.cardGroup('OP')), findsOneWidget);
      expect(find.text('Plains'), findsOneWidget, reason: 'nom une fois');
      expect(find.text('11 = 5 + 6'), findsOneWidget);
      expect(find.text('OTJ 272'), findsOneWidget);
      expect(find.text('BLB 262'), findsOneWidget);
      expect(find.text('×5'), findsOneWidget);
      expect(find.text('×6'), findsOneWidget);
      expect(find.text('Sol Ring'), findsOneWidget);
      expect(find.byType(CardTile), findsNWidgets(3));
      expect(find.text('1 carte modifiée'), findsOneWidget);

      await tester.tap(find.text('BLB 262'));
      verify(() => cubit.openCard(const CardKey('blb-262'))).called(1);
    });

    testWidgets('AC-5 - Counter, tooltip, no regroup on an unsplit card', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(
        tester,
        stateWith(
          preview(
            [plains('otj-272', 11), sol],
            open: const CardKey('otj-272'),
            n: 6,
          ),
        ),
      );
      expect(find.text('Appliquer à'), findsOneWidget);
      expect(find.text('sur 11'), findsOneWidget);
      expect(find.text('Tout regrouper'), findsNothing);
      expect(find.textContaining('· groupe'), findsNothing);
      expect(find.byTooltip('Appliquer à 6 exemplaires'), findsWidgets);

      await tester.tap(find.byKey(ForgeKeys.applyPlus));
      verify(() => cubit.setApplyCount(7)).called(1);
      await tester.tap(find.byKey(ForgeKeys.applyMinus));
      verify(() => cubit.setApplyCount(5)).called(1);
    });

    testWidgets('AC-5 - Split card: group header, carried printings first', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(
        tester,
        stateWith(preview(split, open: const CardKey('blb-262'))),
      );
      expect(find.text('· groupe BLB 262'), findsOneWidget);
      expect(find.text('sur 6'), findsOneWidget);
      expect(
        find.byTooltip('Remettre les 11 exemplaires sur BLB 262'),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.printingsSeparator), findsOneWidget);

      final order = [
        for (final key in ['blb-262', 'otj-272', 'dsk-272', 'otj-277'])
          tester.getTopLeft(find.byKey(ValueKey('printing-$key'))).dx,
      ];
      expect(order, List.of(order)..sort(), reason: 'ouvert, porté, autres');
      final sep = tester.getTopLeft(find.byKey(ForgeKeys.printingsSeparator));
      expect(sep.dx, greaterThan(order[1]));
      expect(sep.dx, lessThan(order[2]));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('printing-otj-272')),
          matching: find.text('×5'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(ForgeKeys.regroupButton));
      verify(cubit.regroupOpen).called(1);
    });

    testWidgets('AC-5 - A single copy shows « 1 exemplaire »', (tester) async {
      await setWindow(tester);
      await _pumpState(
        tester,
        stateWith(
          PreviewState(
            summary: const RunSummary(lineCount: 1, cardCount: 1),
            cards: [sol],
            open: sol.key,
            printings: PrintingsLoad.loading,
          ),
        ),
      );
      expect(find.text('1 exemplaire'), findsOneWidget);
      expect(find.text('Appliquer à'), findsNothing);
    });

    testWidgets('AC-5 - Undo message: Annuler, then gone after 6 s', (
      tester,
    ) async {
      await setWindow(tester);
      final cubit = await _pumpState(
        tester,
        stateWith(
          preview([plains('otj-272', 4), plains('blb-262', 7), sol]).copyWith(
            undo: PreviewUndo(
              kind: PreviewUndoKind.merged,
              name: 'Plains',
              qty: 7,
              code: 'BLB 262',
              previousText: '',
              previous: preview(split),
            ),
          ),
        ),
      );
      expect(find.text('Groupes fusionnés : 7 × BLB 262'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.undoButton));
      verify(cubit.undoPreview).called(1);
      await tester.pump(const Duration(seconds: 6));
      verify(cubit.dismissUndo).called(1);
    });
  });

  group('FT-095 — le PDF est la seule sortie', () {
    const forbidden = [
      'SORTIE',
      "ZIP d'images",
      'PDF imprimable',
      'Les deux',
      'FORMAT DE LA FACE ARRIÈRE',
      'Suffixe',
    ];

    testWidgets('AC-3 - Réglages : ni « Sortie » ni suffixe du verso', (
      tester,
    ) async {
      await setWindow(tester);
      await _pumpState(tester, _idle.copyWith(settingsOpen: true));
      // L'onglet Deck est bien affiché.
      expect(find.text('IMPRESSION'), findsOneWidget);
      for (final copy in forbidden) {
        expect(find.text(copy), findsNothing, reason: copy);
      }
      expect(find.textContaining('ZIP'), findsNothing);

      await tester.tap(
        find.byKey(ForgeKeys.settingsTab(SettingsTab.installation)),
      );
      await tester.pump();
      expect(find.text('À PROPOS'), findsOneWidget);
      for (final copy in forbidden) {
        expect(find.text(copy), findsNothing, reason: copy);
      }
      expect(find.textContaining('ZIP'), findsNothing);
    });

    testWidgets('AC-5 / AC-6 - Terminé : le PDF, sans ZIP nulle part', (
      tester,
    ) async {
      await setWindow(tester);
      await _pumpState(tester, _done);

      expect(find.text('deck-test.pdf'), findsOneWidget);
      expect(find.byKey(ForgeKeys.openPdf), findsOneWidget);
      expect(find.textContaining('.zip'), findsNothing);
      expect(find.textContaining('ZIP'), findsNothing);
      expect(find.text('Slaughter Specialist — carte ignorée'), findsOneWidget);
    });
  });

  // FT-091 AC-10 : avec les vraies polices (Archivo 700 est plus large que
  // les métriques de test), rien ne déborde en 960 × 680.
  group('FT-091 AC-10 — polices embarquées, 960 × 680', () {
    setUpAll(loadBundledFonts);

    for (final (name, state) in [
      ('Repos', _idle),
      ('En cours', _running),
      ('Terminé', _done),
    ]) {
      testWidgets('AC-10 - $name : aucun débordement', (tester) async {
        await setWindow(tester);
        await _pumpState(tester, state);
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      });
    }

    for (final tab in SettingsTab.values) {
      testWidgets('AC-10 - Réglages, onglet ${settingsTabLabel(tab)} : '
          'aucun débordement', (tester) async {
        await setWindow(tester);
        final h = ForgeHarness();
        final cubit = h.build();
        await cubit.start();
        await tester.pumpWidget(_app(cubit));
        await tester.pump();
        await tester.tap(find.text('Réglages…'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ForgeKeys.settingsTab(tab)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await cubit.close();
      });
    }
  });
}
