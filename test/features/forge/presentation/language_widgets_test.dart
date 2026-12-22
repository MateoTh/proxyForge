import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/language_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

// Fenêtre de référence (FT-039 : 680 de contenu sous l'ancienne barre de
// 38 ; FT-107 : la barre fait 64).
const _windowSize = Size(960, 718);

PreviewCard _card(
  String key,
  String name, {
  CardLanguage lang = CardLanguage.en,
  CardLanguage? explicit,
  bool fallback = false,
  bool lowRes = false,
}) {
  final print = key.split('~').first;
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: print.split('-').first,
    number: print.split('-').last,
    qty: 1,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/$key.jpg'),
    identity: 'O-$name',
    lang: lang,
    explicitLang: explicit,
    fallback: fallback,
    lowRes: lowRes,
  );
}

final _kambal = _card(
  'otj-211~fr',
  'Kambal, Profiteering Mayor',
  lang: CardLanguage.fr,
  lowRes: true,
);
final _slaughter = _card('pmid-122p', 'Slaughter Specialist', fallback: true);
final _bolt = _card('2ed-162', 'Lightning Bolt', explicit: CardLanguage.en);

const _fallback = LanguageFallback(
  name: 'Slaughter Specialist',
  code: 'PMID 122p',
  language: CardLanguage.fr,
  printKey: CardKey('pmid-122p'),
);

ForgeState _state({
  bool fallbacksOpen = false,
  PreviewUndo? undo,
  bool settingsOpen = false,
  CardLanguage preferred = CardLanguage.fr,
  LanguageProgress? progress,
}) => ForgeState(
  settings: ForgeSettings(outputDir: '/out', preferredLanguage: preferred),
  engine: readyEngine,
  cache: sampleCache,
  phase: ForgePhase.preview,
  settingsOpen: settingsOpen,
  input: const FileDecklist(name: 'deck-test.txt', text: '…'),
  preview: PreviewState(
    summary: const RunSummary(lineCount: 3, cardCount: 3),
    cards: [_kambal, _slaughter, _bolt],
    preferredLanguage: preferred,
    languageFallbacks: const [_fallback],
    fallbacksOpen: fallbacksOpen,
    undo: undo,
    languageProgress: progress,
  ),
);

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _windowSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  when(() => cubit.openFirstCopy(any())).thenAnswer((_) async {});
  when(() => cubit.setPreferredLanguage(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const ForgePage(thumbnailImage: fakeThumbnail),
      ),
    ),
  );
  return cubit;
}

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(CardLanguage.en);
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-079 — progression', () {
    testWidgets('The summary bar shows the language search progress', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          progress: const LanguageProgress(
            language: CardLanguage.fr,
            done: 34,
            total: 83,
          ),
        ),
      );
      expect(find.textContaining('· Français 34 / 83'), findsOneWidget);
      await _pump(tester, _state());
      expect(find.textContaining('34 / 83'), findsNothing);
    });
  });

  group('FT-079 AC-7 — grille', () {
    testWidgets('Language markers: FR, EN fallback, explicit EN, low res', (
      tester,
    ) async {
      await _pump(tester, _state());
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.cardLanguage(_kambal.key)),
          matching: find.text('FR'),
        ),
        findsOneWidget,
      );
      expect(
        find.byTooltip(
          "Pas d'impression française pour PMID 122p — la carte reste en "
          'anglais.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.cardLanguage(_bolt.key)), findsOneWidget);
      expect(
        find.byTooltip(
          "Image française en basse définition — l'upscale la compense en "
          'partie.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Under an English preference, English cards show nothing', (
      tester,
    ) async {
      await _pump(tester, _state(preferred: CardLanguage.en));
      expect(find.byKey(ForgeKeys.cardLanguage(_bolt.key)), findsNothing);
    });

    testWidgets('Footer counts the fallbacks; « Voir » opens the list', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      expect(find.text('1 restée en anglais'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.fallbacksButton));
      verify(cubit.showFallbacks).called(1);
    });

    testWidgets('The list explains and opens a card', (tester) async {
      final cubit = await _pump(tester, _state(fallbacksOpen: true));
      expect(find.text('Restées en anglais'), findsOneWidget);
      expect(
        find.text("Cette impression n'existe qu'en anglais."),
        findsOneWidget,
      );
      expect(
        find.text(
          'Ouvrez une carte pour choisir une impression qui existe en '
          'français.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.fallbackRow(_slaughter.key)));
      // FT-122 : « Voir » ouvre le premier exemplaire (desktop).
      verify(() => cubit.openFirstCopy(_slaughter.key)).called(1);
    });

    testWidgets('The summary offers Voir and Annuler', (tester) async {
      final cubit = await _pump(
        tester,
        _state(
          undo: PreviewUndo(
            kind: PreviewUndoKind.languageApplied,
            name: 'Français',
            qty: 1,
            code: '',
            fallbacks: 1,
            previousText: '…',
            previous: PreviewState(
              summary: const RunSummary(lineCount: 3, cardCount: 3),
            ),
          ),
        ),
      );
      expect(
        find.text(
          'Français appliqué : 1 carte en français, 1 restée en anglais',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.undoSecondary));
      verify(cubit.showFallbacks).called(1);
      await tester.pump(const Duration(seconds: 7));
    });
  });

  group('FT-079 AC-5 — réglage', () {
    // FT-132 : la ligne « Langue des cartes » ouvre « Cartes et
    // illustration » (RB12), suivie de la note des fiches.
    testWidgets('Cartes et illustration carries « Langue des cartes »', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(settingsOpen: true));
      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.cards)),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(SettingsPanel),
          matching: find.text('Langue des cartes'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SettingsPanel),
          matching: find.text('Langue préférée'),
        ),
        findsNothing,
      );
      // Le menu et le résumé de la ligne du groupe.
      expect(find.text('Français'), findsNWidgets(2));
      expect(
        find.textContaining("S'applique aux cartes dont la langue"),
        findsNothing,
      );
      await tester.ensureVisible(find.byKey(ForgeKeys.languageMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.languageMenu));
      await tester.pumpAndSettle();
      expect(find.text('Chinois traditionnel'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.languageOption(CardLanguage.de)));
      await tester.pumpAndSettle();
      verify(() => cubit.setPreferredLanguage(CardLanguage.de)).called(1);
    });
  });
}
