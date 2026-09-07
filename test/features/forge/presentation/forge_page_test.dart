import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/upscayl_status.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../support/forge_fakes.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _windowSize = Size(960, 680);

const _idle = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
  upscayl: detectedUpscayl,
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
    zipPath: '/out/deck-test.zip',
    fileCount: 71,
    bytes: 412000000,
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
      'Modèle',
      'Réglages…',
      'Upscayl détecté',
      '/Applications/Upscayl.app',
      'Forger',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    expect(find.textContaining('Déposez une decklist'), findsOneWidget);
    expect(find.text('upscayl-standard-4x'), findsOneWidget);
    expect(_isEnabled(tester, find.text('Forger')), isFalse);
    expect(find.text('Annuler'), findsNothing);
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

  testWidgets('AC-2 - Missing Upscayl line', (tester) async {
    await setWindow(tester);
    await _pumpState(
      tester,
      _idle.copyWith(
        upscayl: const UpscaylMissing(),
        settings: const ForgeSettings(outputDir: '/out'),
      ),
    );

    expect(find.text('Upscayl introuvable'), findsOneWidget);
    expect(find.text('Continuer sans upscale'), findsOneWidget);
    expect(find.text('Upscayl détecté'), findsNothing);
    expect(find.text('—'), findsWidgets, reason: 'model menu shows a dash');
  });

  testWidgets('AC-3 - Running screen shows summary, steps and Annuler', (
    tester,
  ) async {
    await setWindow(tester);
    await _pumpState(tester, _running);

    for (final copy in [
      'deck-test.txt',
      '— 68 lignes, 71 cartes',
      '×2 · upscayl-standard-4x',
      'Parsing de la decklist',
      'Résolution Scryfall',
      'Téléchargement',
      'Upscale',
      'Construction du ZIP',
      '41 / 64 images (23 depuis le cache)',
      'Annuler',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Forger'), findsNothing);
    expect(find.text('Choisir un fichier…'), findsNothing);
  });

  testWidgets('AC-4 - Done screen on macOS and Windows', (tester) async {
    await setWindow(tester);
    await _pumpState(tester, _done, platform: TargetPlatform.macOS);

    expect(find.text('deck-test.zip'), findsOneWidget);
    expect(find.text('— 71 fichiers, 412\u00a0Mo'), findsOneWidget);
    expect(find.text('/out/deck-test.zip'), findsOneWidget);
    expect(find.text('Révéler dans le Finder'), findsOneWidget);
    expect(find.text('Nouvelle decklist'), findsOneWidget);

    await _pumpState(tester, _done, platform: TargetPlatform.windows);
    expect(find.text('Révéler dans l\u2019Explorateur'), findsOneWidget);
    expect(find.text('Révéler dans le Finder'), findsNothing);
  });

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

  testWidgets('AC-6 - Settings panel opens, previews the suffix live, closes', (
    tester,
  ) async {
    await setWindow(tester);
    final h = ForgeHarness();
    final cubit = h.build();
    await cubit.start();
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.text('Format de la face arrière'), findsNothing);
    await tester.tap(find.text('Réglages…'));
    await tester.pumpAndSettle();

    for (final copy in [
      'Réglages',
      'Format de la face arrière',
      'Suffixe',
      'Aperçu',
      'Kambal, Profiteering Mayor [2] (back).png',
      'Convention attendue par Proxxied non confirmée',
      'Fond perdu (bleed)',
      'Cache',
      '~/Library/Caches/proxyforge',
      '1,3\u00a0Go · 412 images',
      'Vider le cache',
      'Upscayl',
      'Détecté automatiquement',
      'Choisir manuellement…',
      'Dossier de sortie',
      '/out',
      'Modifier…',
    ]) {
      expect(find.text(copy), findsOneWidget, reason: copy);
    }

    expect(
      find.text('/Applications/Upscayl.app'),
      findsNWidgets(2),
      reason: 'indicator + settings panel',
    );

    await tester.enterText(find.byKey(ForgeKeys.suffixField), '_back');
    await tester.pump();
    expect(
      find.text('Kambal, Profiteering Mayor [2]_back.png'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(ForgeKeys.settingsClose));
    await tester.pumpAndSettle();
    expect(find.text('Format de la face arrière'), findsNothing);
  });

  testWidgets('AC-6 - Réglages… is disabled while running', (tester) async {
    await setWindow(tester);
    await _pumpState(tester, _running);
    expect(find.text('Réglages…'), findsNothing);
  });

  testWidgets('AC-7 - Theme tokens', (tester) async {
    final light = forgeTheme(Brightness.light).extension<ForgeColors>()!;
    expect(light.bg, const Color(0xFFF8F9FC));
    expect(light.pr, const Color(0xFF3660F4));
    expect(light.prt, const Color(0xFF3660F4));
    expect(light.fg3, const Color(0xFF57617A));
    expect(light.ok, const Color(0xFF2BA198));
    expect(light.er, const Color(0xFFFF334C));

    final dark = forgeTheme(Brightness.dark).extension<ForgeColors>()!;
    expect(dark.bg, const Color(0xFF161A2B));
    expect(dark.sf, const Color(0xFF1C1D24));
    expect(dark.prt, const Color(0xFF94B5FC));
    expect(dark.fg1, const Color(0xFFF8F9FC));
    expect(dark.ok, const Color(0xFF64D3C5));
    expect(dark.wa, const Color(0xFFFED173));

    expect(
      forgeTheme(Brightness.light).textTheme.bodyMedium?.fontFamily,
      'Inter',
    );
    expect(forgeMonoFamily, 'Menlo');
    expect(forgeMonoFallback, ['Consolas', 'monospace']);
  });

  testWidgets('AC-8 (FT-006) - Upscale skipped copy by reason', (tester) async {
    await setWindow(tester);
    final cases = {
      UpscaleSkipReason.failed:
          'upscayl a échoué, le ZIP contient les images brutes',
      UpscaleSkipReason.notInstalled:
          'Upscayl introuvable, le ZIP contient les images brutes',
      UpscaleSkipReason.unavailable:
          'Cette version ne sait pas encore upscaler',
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
}
