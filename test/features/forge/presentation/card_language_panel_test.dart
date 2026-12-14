import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

/// FT-080 AC-0, AC-6, AC-7 : sélecteur « Langue », menu, repères de bande,
/// note « seule langue », quantités par langue, autre impression.

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

// Fenêtre de référence (FT-039 : 680 de contenu sous l'ancienne barre de
// 38 ; FT-107 : la barre fait 64).
const _windowSize = Size(960, 718);

Printing _print(
  String set,
  String number, {
  String lang = 'en',
  bool low = false,
}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: lang,
  name: 'Swords to Plowshares',
  printedName: lang == 'en' ? null : 'Retour au pays',
  artist: 'Artiste $set',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/$set-$number-$lang.jpg'),
  layout: 'normal',
  lowRes: low,
);

PreviewCard _card(
  String key,
  String name, {
  String oracle = 'OSW',
  CardLanguage lang = CardLanguage.en,
  CardLanguage? explicit,
  bool fallback = false,
  bool lowRes = false,
  int qty = 1,
}) {
  final print = key.split('~').first;
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: print.split('-').first,
    number: print.split('-').last,
    qty: qty,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/$key.jpg'),
    identity: oracle,
    lang: lang,
    explicitLang: explicit,
    fallback: fallback,
    lowRes: lowRes,
    printedName: lang == CardLanguage.fr ? 'Retour au pays' : null,
  );
}

final _swords = _card(
  'moc-211~fr',
  'Swords to Plowshares',
  lang: CardLanguage.fr,
  lowRes: true,
);
final _slaughter = _card(
  'pmid-122p',
  'Slaughter Specialist',
  oracle: 'OS',
  fallback: true,
);

final _catalogs = {
  'OSW': [_print('moc', '211'), _print('sld', '2167'), _print('frc', '37')],
  'OS': [_print('mid', '122'), _print('pmid', '122p')],
  'OP': [_print('dsk', '272'), _print('otj', '272')],
};

ForgeState _state({
  required List<PreviewCard> cards,
  CardKey? open,
  Map<CardKey, List<PrintLanguage>> printLanguages = const {},
  Set<CardKey> printLanguagesFailed = const {},
  Map<String, List<Printing>> languagePrintings = const {},
  bool fallbacksOpen = false,
}) => ForgeState(
  settings: const ForgeSettings(
    outputDir: '/out',
    preferredLanguage: CardLanguage.fr,
  ),
  engine: readyEngine,
  cache: sampleCache,
  phase: ForgePhase.preview,
  input: const FileDecklist(name: 'deck.txt', text: '…'),
  preview: PreviewState(
    summary: RunSummary(lineCount: cards.length, cardCount: cards.length),
    cards: cards,
    preferredLanguage: CardLanguage.fr,
    open: open,
    catalogs: _catalogs,
    printings: PrintingsLoad.ready,
    printLanguages: printLanguages,
    printLanguagesFailed: printLanguagesFailed,
    languagePrintings: languagePrintings,
    fallbacksOpen: fallbacksOpen,
  ),
);

ForgeState _swordsOpen({
  Map<CardKey, List<PrintLanguage>>? printLanguages,
  Set<CardKey> failed = const {},
  CardLanguage? explicit,
}) {
  final card = explicit == null
      ? _swords
      : _card('moc-211', 'Swords to Plowshares', explicit: explicit);
  return _state(
    cards: [card],
    open: card.key,
    printLanguages:
        printLanguages ??
        {
          const CardKey('moc-211'): const [
            PrintLanguage(CardLanguage.en, lowRes: false),
            PrintLanguage(CardLanguage.fr, lowRes: true),
            PrintLanguage(CardLanguage.de, lowRes: true),
          ],
        },
    printLanguagesFailed: failed,
    languagePrintings: {
      'OSW/fr': [
        _print('frc', '37', lang: 'fr'),
        _print('moc', '211', lang: 'fr', low: true),
      ],
    },
  );
}

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _windowSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  when(() => cubit.setGroupLanguage(any())).thenAnswer((_) async {});
  when(() => cubit.retryLanguages()).thenAnswer((_) async {});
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

Finder _inPrint(String key, Finder f) =>
    find.descendant(of: find.byKey(ValueKey('printing-$key')), matching: f);

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(CardLanguage.en);
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-080 AC-0 — impression courante d\'une carte localisée', () {
    // FT-123 (pivot annoncé) : « Impressions » suit l'ordre du catalogue,
    // l'impression courante n'est plus mise en tête ; « Cet exemplaire »
    // la montre en premier.
    testWidgets('MOC 211 is « Sélectionnée » for a French card', (
      tester,
    ) async {
      await _pump(tester, _swordsOpen());
      expect(_inPrint('moc-211', find.text('Sélectionnée')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.thisCopy),
          matching: find.text('MOC 211'),
        ),
        findsOneWidget,
      );
    });
  });

  group('FT-080 AC-6 — sélecteur et menu', () {
    testWidgets('The selector follows the preferred language', (tester) async {
      await _pump(tester, _swordsOpen());
      final selector = find.byKey(ForgeKeys.languageSelector);
      expect(find.text('Langue'), findsOneWidget);
      expect(
        find.descendant(of: selector, matching: find.text('FR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: selector, matching: find.text('Français')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: selector, matching: find.text('· préférée')),
        findsOneWidget,
      );
    });

    testWidgets('A language chosen by hand has no suffix', (tester) async {
      await _pump(tester, _swordsOpen(explicit: CardLanguage.en));
      final selector = find.byKey(ForgeKeys.languageSelector);
      expect(
        find.descendant(of: selector, matching: find.text('Anglais')),
        findsOneWidget,
      );
      expect(find.text('· préférée'), findsNothing);
    });

    testWidgets('The menu lists the preferred language then the languages', (
      tester,
    ) async {
      final cubit = await _pump(tester, _swordsOpen());
      await tester.tap(find.byKey(ForgeKeys.languageSelector));
      await tester.pumpAndSettle();
      // FT-098 : le bandeau de l'Aperçu dit aussi « Langue préférée ».
      expect(find.text('Langue préférée'), findsNWidgets(2));
      expect(find.text('(Français)'), findsOneWidget);
      expect(find.text('Langues de MOC 211'), findsOneWidget);
      expect(find.text('Allemand'), findsOneWidget);
      expect(find.text('basse déf.'), findsNWidgets(3));
      await tester.tap(find.byKey(ForgeKeys.languageMenuItem(CardLanguage.en)));
      await tester.pumpAndSettle();
      verify(() => cubit.setGroupLanguage(CardLanguage.en)).called(1);
    });

    testWidgets('« Langue préférée » clears the choice', (tester) async {
      final cubit = await _pump(tester, _swordsOpen(explicit: CardLanguage.en));
      await tester.tap(find.byKey(ForgeKeys.languageSelector));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.languageMenuPreferred));
      await tester.pumpAndSettle();
      verify(() => cubit.setGroupLanguage(null)).called(1);
    });

    testWidgets('Loading, then failure with retry', (tester) async {
      await _pump(tester, _swordsOpen(printLanguages: const {}));
      await tester.tap(find.byKey(ForgeKeys.languageSelector));
      await tester.pumpAndSettle();
      expect(find.text('Chargement…'), findsOneWidget);
    });

    testWidgets('A failure offers to retry', (tester) async {
      final cubit = await _pump(
        tester,
        _swordsOpen(
          printLanguages: const {},
          failed: {const CardKey('moc-211')},
        ),
      );
      await tester.tap(find.byKey(ForgeKeys.languageSelector));
      await tester.pumpAndSettle();
      expect(find.text('Langues indisponibles'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.languagesRetry));
      await tester.pumpAndSettle();
      verify(() => cubit.retryLanguages()).called(1);
    });

    testWidgets('A print only in English: disabled selector and note', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          cards: [_slaughter],
          open: _slaughter.key,
          printLanguages: {
            const CardKey('pmid-122p'): const [
              PrintLanguage(CardLanguage.en, lowRes: false),
            ],
          },
          languagePrintings: {
            'OS/fr': [_print('mid', '122', lang: 'fr')],
          },
        ),
      );
      final selector = find.byKey(ForgeKeys.languageSelector);
      expect(
        find.descendant(of: selector, matching: find.text('Anglais')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: selector, matching: find.text('· seule langue')),
        findsOneWidget,
      );
      await tester.tap(selector, warnIfMissed: false);
      await tester.pumpAndSettle();
      // Pas de menu : seul le bandeau de l'Aperçu (FT-098) le dit.
      expect(find.text('Langue préférée'), findsOneWidget);
      expect(
        find.text(
          // FT-098 (L2) : la note passe au pied du panneau.
          "PMID 122p n'existe pas en français : la carte reste en anglais. "
          'Les impressions marquées FR existent en français.',
        ),
        findsOneWidget,
      );
    });
  });

  group('FT-080 AC-7 — bande et liste', () {
    testWidgets('Each print says whether it exists in French', (tester) async {
      await _pump(tester, _swordsOpen());
      expect(_inPrint('frc-37', find.text('FR')), findsOneWidget);
      // FT-098 (L2) : puce « EN seulement » sur desktop.
      expect(_inPrint('sld-2167', find.text('EN seulement')), findsOneWidget);
      expect(
        _inPrint(
          'moc-211',
          find.byKey(ForgeKeys.printingLowRes(const CardKey('moc-211'))),
        ),
        findsOneWidget,
      );
      expect(
        _inPrint(
          'frc-37',
          find.byKey(ForgeKeys.printingLowRes(const CardKey('frc-37'))),
        ),
        findsNothing,
      );
    });

    testWidgets('No marker while the French prints are unknown', (
      tester,
    ) async {
      await _pump(tester, _state(cards: [_swords], open: _swords.key));
      expect(find.text('pas en FR'), findsNothing);
    });

    testWidgets('Two groups on one print show their language', (tester) async {
      final fr = _card(
        'otj-272~fr',
        'Plains',
        oracle: 'OP',
        lang: CardLanguage.fr,
        qty: 6,
      );
      final en = _card(
        'otj-272',
        'Plains',
        oracle: 'OP',
        explicit: CardLanguage.en,
        qty: 5,
      );
      final state = _state(cards: [fr, en], open: fr.key);
      await _pump(
        tester,
        state.copyWith(
          preview: state.preview!.copyWith(openCopy: const CopyRef('OP', 0)),
        ),
      );
      // FT-123 (pivot annoncé) : plus de « ×6 FR » / « ×5 EN » sur la
      // vignette ; « Déjà appliqués » montre l'autre groupe avec sa langue.
      expect(_inPrint('otj-272', find.text('×6 FR')), findsNothing);
      final applied = find.byKey(ForgeKeys.appliedArt(0));
      expect(
        find.descendant(of: applied, matching: find.text('5 exemplaires')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: applied, matching: find.text('EN')),
        findsOneWidget,
      );
    });

    testWidgets('The fallback list names another French print', (tester) async {
      await _pump(
        tester,
        _state(
          cards: [_swords, _slaughter],
          fallbacksOpen: true,
          languagePrintings: {
            'OS/fr': [_print('mid', '122', lang: 'fr')],
          },
        ),
      );
      expect(
        find.text(
          "Cette impression n'existe qu'en anglais. · MID 122 existe en français.",
        ),
        findsOneWidget,
      );
    });
  });
}
