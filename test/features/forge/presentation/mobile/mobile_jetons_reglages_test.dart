// FT-103 — jetons du deck dans l'Aperçu (MB11) et Réglages en liste unique
// (MB12).
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/token_pairer.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart'
    show formatBytes;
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

const _phone = Size(390, 844);

const _settings = ForgeSettings(
  outputDir: '/docs/proxyforge',
  skipUpscale: true,
  print: PrintSettings(
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    duplex: Duplex.longEdge,
    backPreset: BackPreset.classic,
  ),
);

final _thumb = Uri.parse('https://cards.scryfall.io/normal/front/x.jpg');

const _kambalKey = CardKey('otj-211');
const _treasureKey = CardKey('tafr-15');
const _soldierKey = CardKey('tmkc-3');
const _foodKey = CardKey('tmid-3');

PreviewCard _card(
  CardKey key,
  String name,
  String set,
  String number, {
  int qty = 1,
}) => PreviewCard(
  key: key,
  originalKey: key,
  name: name,
  set: set,
  number: number,
  qty: qty,
  dfc: false,
  thumbnailUrl: _thumb,
  identity: 'o-${key.value}',
);

final _treasure = PreviewToken(
  card: _card(_treasureKey, 'Treasure', 'tafr', '15', qty: 3),
  kind: CardKind.token,
  enabled: true,
);

final _soldier = PreviewToken(
  card: _card(_soldierKey, 'Soldier', 'tmkc', '3'),
  kind: CardKind.token,
  enabled: true,
);

final _food = PreviewToken(
  card: _card(_foodKey, 'Food', 'tmid', '3'),
  kind: CardKind.token,
  enabled: false,
);

final _preview = PreviewState(
  summary: const RunSummary(lineCount: 1, cardCount: 1),
  cards: [_card(_kambalKey, 'Kambal, Profiteering Mayor', 'otj', '211')],
  tokens: [_treasure, _soldier, _food],
  // MB11 : simple face (le mode par défaut est le recto-verso).
  tokenDuplex: false,
);

final _previewState = ForgeState(
  settings: _settings,
  engine: const EngineUnavailable(),
  cache: sampleCache,
  phase: ForgePhase.preview,
  input: const PastedDecklist('1 Kambal, Profiteering Mayor (OTJ) 211'),
  preview: _preview,
);

const _cache = CacheStats(path: '/c', bytes: 312000000, imageCount: 9);

const _settingsState = ForgeState(
  settings: _settings,
  engine: EngineUnavailable(),
  cache: _cache,
  settingsOpen: true,
  input: PastedDecklist('1 Sol Ring (C21) 263'),
);

ForgeState _withPrint(PrintSettings Function(PrintSettings) edit) =>
    _settingsState.copyWith(
      settings: _settings.copyWith(print: edit(_settings.print)),
    );

Widget _app(ForgeCubit cubit) => MaterialApp(
  theme: forgeTheme(Brightness.light),
  home: BlocProvider<ForgeCubit>.value(
    value: cubit,
    child: const MobileForgePage(thumbnailImage: fakeThumbnail),
  ),
);

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(_app(cubit));
  await _settle(tester);
  return cubit;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Fait défiler la grille de l'Aperçu jusqu'à [finder].
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // Construit dans la zone de cache, pas forcément à l'écran.
  await tester.ensureVisible(finder);
  await tester.pump();
}

String _tile(CardKey front) => ForgeKeys.tokenTile(front, null);

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('fallback'));
    registerFallbackValue(
      const TokenPairing(front: CardKey('f'), back: null, qty: 1),
    );
    registerFallbackValue(Duplex.off);
    registerFallbackValue(CutMarks.front);
    registerFallbackValue(ColorPreset.neutral);
    registerFallbackValue(BackPreset.classic);
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-103 copy', () {
    test('The Aperçu subtitle counts the checked tokens', () {
      expect(
        mobilePreviewSubtitle(18, 22, tokens: 2),
        '18 cartes · 22 exemplaires · 2 jetons',
      );
      expect(
        mobilePreviewSubtitle(18, 22, tokens: 1),
        '18 cartes · 22 exemplaires · 1 jeton',
      );
      expect(mobilePreviewSubtitle(18, 22), '18 cartes · 22 exemplaires');
      expect(mobileTokenHintText, contains('// Jetons'));
      expect(
        mobileUpscaleLine,
        'Upscale indisponible sur mobile : il reste réservé à proxyforge '
        'Desktop.',
      );
      expect(duplexValueLabel(Duplex.off), 'Non');
      expect(duplexValueLabel(Duplex.longEdge), 'Bord long');
      expect(cacheSizeValue(_cache), formatBytes(312000000));
    });
  });

  group('FT-103 AC-1 — MB11 section', () {
    testWidgets('The tokens sit at the end of the Aperçu grid', (tester) async {
      await _pump(tester, _previewState);
      expect(find.text('1 carte · 1 exemplaire · 2 jetons'), findsOneWidget);
      await _scrollTo(tester, find.byKey(MobileKeys.tokenHeader));
      expect(tester.getSize(find.byKey(MobileKeys.tokenHeader)).height, 48);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.tokenHeader),
          matching: find.text('Jetons'),
        ),
        findsOneWidget,
      );
      expect(find.text('3 détectés · 2 à imprimer'), findsOneWidget);
      expect(find.text('Tout décocher'), findsOneWidget);
      expect(
        find.byKey(MobileKeys.tokenModeTab(TokenMode.duplex)),
        findsOneWidget,
      );
      await _scrollTo(tester, find.byKey(MobileKeys.tokenHint));
      expect(
        find.textContaining('Ajoutez les vôtres', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('JETONS'), findsNothing);
      expect(find.textContaining('+ 2 jetons'), findsNothing);
    });

    testWidgets('An old « tokensOpen » still shows the Aperçu', (tester) async {
      await _pump(
        tester,
        _previewState.copyWith(preview: _preview.copyWith(tokensOpen: true)),
      );
      expect(find.byKey(MobileKeys.previewForgeButton), findsOneWidget);
      expect(find.byKey(const Key('mobile.tokens.back')), findsNothing);
    });

    testWidgets('The Repos has no Jetons row', (tester) async {
      await _pump(
        tester,
        const ForgeState(
          settings: _settings,
          engine: EngineUnavailable(),
          input: PastedDecklist('1 Sol Ring (C21) 263'),
        ),
      );
      expect(find.byKey(const Key('mobile.row.tokens')), findsNothing);
    });

    testWidgets('Tout décocher unchecks every token', (tester) async {
      final cubit = await _pump(tester, _previewState);
      await _scrollTo(tester, find.byKey(MobileKeys.tokensCheckAll));
      await tester.tap(find.byKey(MobileKeys.tokensCheckAll));
      verify(() => cubit.setAllTokens(false)).called(1);
    });
  });

  group('FT-103 AC-2 — MB11 tuile', () {
    // FT-126 (pivot annoncé) : Treasure ×3 est un éventail en simple face,
    // avec une case et un compteur tactiles pour tous ses exemplaires.
    testWidgets('Touch stepper, checkbox and slices of a fan', (tester) async {
      final cubit = await _pump(tester, _previewState);
      when(() => cubit.openCopy(any(), any())).thenAnswer((_) async {});
      final id = 'o-${_treasureKey.value}';
      final tile = ForgeKeys.tokenFanTile(id);
      await _scrollTo(tester, find.byKey(ForgeKeys.tokenStepper(tile)));
      expect(
        tester.getSize(find.byKey(ForgeKeys.tokenStepper(tile))).height,
        36,
      );
      expect(
        tester.getSize(find.byKey(ForgeKeys.tokenCheckbox(tile))).height,
        greaterThanOrEqualTo(44),
      );
      expect(find.byKey(ForgeKeys.copyFan(id)), findsOneWidget);

      await tester.tap(find.byKey(ForgeKeys.tokenPlus(tile)));
      verify(() => cubit.stepTokenGroup(id, 1)).called(1);

      await _scrollTo(tester, find.byKey(ForgeKeys.tokenCheckbox(tile)));
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(tile)));
      verify(() => cubit.setTokenGroupEnabled(id, false)).called(1);

      await tester.tap(find.byKey(ForgeKeys.copyTile(id, 2)));
      verify(() => cubit.openCopy(id, 2)).called(1);
    });

    testWidgets('An unchecked token toggles back on', (tester) async {
      final cubit = await _pump(tester, _previewState);
      final tile = _tile(_foodKey);
      await _scrollTo(tester, find.byKey(ForgeKeys.tokenCheckbox(tile)));
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(tile)));
      verify(() => cubit.toggleToken(_foodKey)).called(1);
    });

    testWidgets('Duplex: the back link opens the back sheet', (tester) async {
      final duplex = _previewState.copyWith(
        preview: _preview.copyWith(
          tokens: [_treasure, _food],
          tokenDuplex: true,
        ),
      );
      final cubit = await _pump(tester, duplex);
      final tile = _tile(_treasureKey);
      await _scrollTo(tester, find.byKey(ForgeKeys.tokenBackAction(tile)));
      expect(find.text('Ajouter un dos'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.tokenBackAction(tile)));
      verify(() => cubit.openBackPicker(_treasureKey)).called(1);

      await _pump(
        tester,
        duplex.copyWith(
          preview: duplex.preview!.copyWith(backPicker: _treasureKey),
        ),
      );
      expect(find.byKey(MobileKeys.backSheetScrim), findsOneWidget);
    });
  });

  group('FT-103 AC-3 — MB12 liste', () {
    testWidgets('One list in three groups, no tabs', (tester) async {
      await _pump(tester, _settingsState);
      expect(find.text('Réglages'), findsOneWidget);
      for (final title in ['Impression', 'Cartes', 'Fichiers']) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      for (final banned in [
        'IMPRESSION',
        'IMAGE DU DOS',
        'FICHIERS',
        'CACHE',
        'Deck',
        'Installation',
        'Sens de retournement',
        'Langue préférée',
        'Proposer l’impression à la fin',
      ]) {
        expect(find.text(banned), findsNothing, reason: banned);
      }
      expect(find.byType(Switch), findsNothing);
      expect(
        tester.getSize(find.byKey(MobileKeys.rowDuplex)).height,
        greaterThanOrEqualTo(50),
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.rowDuplex),
          matching: find.text('Bord long'),
        ),
        findsOneWidget,
      );
    });
  });

  group('FT-103 AC-4 — MB12 Impression', () {
    testWidgets('Recto-verso offers three choices', (tester) async {
      final cubit = await _pump(tester, _settingsState);
      await tester.tap(find.byKey(MobileKeys.rowDuplex));
      await _settle(tester);
      expect(
        find.byKey(MobileKeys.duplexOption(Duplex.shortEdge)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MobileKeys.duplexOption(Duplex.off)));
      await _settle(tester);
      verify(() => cubit.setDuplex(Duplex.off)).called(1);
    });

    testWidgets('Traits de coupe picks Aucun', (tester) async {
      final cubit = await _pump(tester, _settingsState);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.rowCutMarks),
          matching: find.text('Recto'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MobileKeys.rowCutMarks));
      await _settle(tester);
      await tester.tap(find.byKey(MobileKeys.cutMarksOption(CutMarks.none)));
      await _settle(tester);
      verify(() => cubit.setCutMarks(CutMarks.none)).called(1);
    });

    testWidgets('Dos de carte opens the back tiles', (tester) async {
      final cubit = await _pump(tester, _settingsState);
      when(() => cubit.chooseBackPreset(any())).thenAnswer((_) async {});
      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.rowBack),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(MobileKeys.rowBack));
      await _settle(tester);
      await tester.tap(find.byKey(MobileKeys.backTile(BackPreset.proxy)));
      await _settle(tester);
      verify(() => cubit.chooseBackPreset(BackPreset.proxy)).called(1);
    });

    testWidgets('Without duplex the back row is inert', (tester) async {
      await _pump(tester, _withPrint((p) => p.copyWith(duplex: Duplex.off)));
      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.rowBack),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(MobileKeys.rowBack), warnIfMissed: false);
      await _settle(tester);
      expect(find.byKey(MobileKeys.backTile(BackPreset.proxy)), findsNothing);
    });

    testWidgets('Silhouette makes the mark rows inert', (tester) async {
      await _pump(
        tester,
        _withPrint((p) => p.copyWith(cutLayout: CutLayout.silhouette)),
      );
      await tester.tap(find.byKey(MobileKeys.rowCutMarks), warnIfMissed: false);
      await _settle(tester);
      expect(
        find.byKey(MobileKeys.cutMarksOption(CutMarks.none)),
        findsNothing,
      );
      expect(find.byKey(MobileKeys.calibrationButton), findsOneWidget);
    });
  });

  group('FT-103 AC-5 — MB12 Cartes et Fichiers', () {
    testWidgets('Couleur d’impression offers the presets only', (tester) async {
      final cubit = await _pump(tester, _settingsState);
      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.rowColor),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.rowColor),
          matching: find.text('Neutre'),
        ),
        findsOneWidget,
      );
      expect(find.text('Langue des cartes'), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.rowColor));
      await _settle(tester);
      expect(
        find.byKey(MobileKeys.colorOption(ColorPreset.custom)),
        findsNothing,
      );
      await tester.tap(find.byKey(MobileKeys.colorOption(ColorPreset.vivid)));
      await _settle(tester);
      verify(() => cubit.setColorPreset(ColorPreset.vivid)).called(1);
    });

    testWidgets('Images des cartes opens « Vider le cache »', (tester) async {
      final cubit = await _pump(tester, _settingsState);
      when(cubit.clearCache).thenAnswer((_) async {});
      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.rowCache),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.rowCache),
          matching: find.text(formatBytes(312000000)),
        ),
        findsOneWidget,
      );
      expect(find.text(mobileUpscaleLine), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.rowCache));
      await _settle(tester);
      await tester.tap(find.byKey(MobileKeys.clearCacheButton));
      await _settle(tester);
      verify(() => cubit.clearCache()).called(1);
    });
  });
}
