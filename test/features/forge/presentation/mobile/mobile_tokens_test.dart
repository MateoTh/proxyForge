import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/docs/proxyforge',
  skipUpscale: true,
  output: OutputKind.pdf,
  print: PrintSettings(paper: PaperSize.a4),
);

final _thumb = Uri.parse('https://cards.scryfall.io/normal/front/x.jpg');

const _kambalKey = CardKey('otj-211');
const _treasureKey = CardKey('tafr-15');
const _foodKey = CardKey('tmid-3');
const _clueKey = CardKey('tsnc-1');
const _coinKey = CardKey('tdfc-1');

PreviewCard _card(
  CardKey key,
  String name,
  String set,
  String number, {
  int qty = 1,
  bool dfc = false,
  String? oracleId,
}) => PreviewCard(
  key: key,
  originalKey: key,
  name: name,
  set: set,
  number: number,
  qty: qty,
  dfc: dfc,
  thumbnailUrl: _thumb,
  oracleId: oracleId,
);

final _treasure = PreviewToken(
  card: _card(_treasureKey, 'Treasure', 'tafr', '15', qty: 4, oracleId: 'o-t'),
  kind: CardKind.token,
  enabled: true,
  // `CardKey` redéfinit `==` : pas de set constant.
  creators: {_kambalKey},
);

final _food = PreviewToken(
  card: _card(_foodKey, 'Food', 'tmid', '3', qty: 1),
  kind: CardKind.token,
  enabled: false,
);

final _clue = PreviewToken(
  card: _card(_clueKey, 'Clue', 'tsnc', '1', qty: 2),
  kind: CardKind.token,
  enabled: true,
);

final _coin = PreviewToken(
  card: _card(_coinKey, 'Coin', 'tdfc', '1', dfc: true),
  kind: CardKind.token,
  enabled: true,
);

final _preview = PreviewState(
  summary: const RunSummary(lineCount: 3, cardCount: 71),
  cards: [_card(_kambalKey, 'Kambal, Profiteering Mayor', 'otj', '211')],
  tokens: [_treasure, _food, _coin],
  tokensOpen: true,
);

final _base = ForgeState(
  settings: _settings,
  engine: const EngineUnavailable(),
  cache: sampleCache,
  phase: ForgePhase.preview,
  input: const PastedDecklist('1 Kambal, Profiteering Mayor (OTJ) 211'),
  preview: _preview,
);

Printing _printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Treasure',
  printedName: null,
  artist: 'Someone',
  frameEffects: const [],
  releasedAt: DateTime(2021),
  paper: true,
  digital: false,
  thumbnailUrl: _thumb,
  layout: 'token',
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
  setUpAll(() {
    registerFallbackValue(const CardKey('fallback'));
    registerFallbackValue(
      const ArtworkVariant(
        set: 'x',
        number: '0',
        languages: {},
        isCurrent: false,
      ),
    );
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-049 AC-2/3/4 — écran Jetons autonome', () {
    testWidgets('AC-2/3/4 - Own screen, mode, rows, style and back links', (
      tester,
    ) async {
      final cubit = await _pump(tester, _base);
      when(() => cubit.openCard(any())).thenAnswer((_) async {});

      // En-tête ; plus de bandeau Cartes ; segmenté de mode.
      expect(find.text('Jetons'), findsOneWidget);
      expect(find.text('3 détectés'), findsOneWidget);
      expect(find.text('CARTES'), findsNothing);
      expect(find.text('Aperçu des cartes'), findsNothing);
      expect(find.text('Simple face'), findsOneWidget);
      expect(find.text('Recto-verso'), findsOneWidget);

      // Lignes : nom, créateurs, sous-ligne Dos selon l'état.
      expect(find.text('Treasure'), findsOneWidget);
      expect(find.text('Kambal, Profiteering Mayor'), findsOneWidget);
      expect(find.text('Ajouter un dos'), findsOneWidget);
      expect(find.text('Déjà recto-verso'), findsOneWidget);
      // Food est décoché : pas de sous-ligne Dos.
      expect(find.byKey(MobileKeys.tokenBack(_foodKey)), findsNothing);
      expect(find.text('4'), findsOneWidget);

      await tester.tap(find.byKey(MobileKeys.tokenStyle(_treasureKey)));
      verify(() => cubit.openCard(_treasureKey)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokenBack(_treasureKey)));
      verify(() => cubit.openBackPicker(_treasureKey)).called(1);

      // Double face : le lien est inerte.
      await tester.tap(find.byKey(MobileKeys.tokenBack(_coinKey)));
      verifyNever(() => cubit.openBackPicker(_coinKey));

      await tester.tap(find.byKey(MobileKeys.tokenModeTab(TokenMode.single)));
      verify(() => cubit.setTokenDuplex(false)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokenCheck(_foodKey)));
      verify(() => cubit.toggleToken(_foodKey)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokensCheckAll));
      verify(() => cubit.setAllTokens(false)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokensBack));
      verify(cubit.closePreview).called(1);
    });

    testWidgets('AC-4 - A pinned back reads « Dos : Food »', (tester) async {
      await _pump(
        tester,
        _base.copyWith(
          preview: _preview.copyWith(
            tokens: [_treasure, _food.copyWith(enabled: true)],
            tokenPins: {_treasureKey: _foodKey},
          ),
        ),
      );

      expect(find.text('Dos : Food'), findsOneWidget);
    });

    testWidgets('AC-3 - Single-face mode hides the back links', (tester) async {
      final cubit = await _pump(
        tester,
        _base.copyWith(preview: _preview.copyWith(tokenDuplex: false)),
      );

      expect(find.byKey(MobileKeys.tokenBack(_treasureKey)), findsNothing);
      expect(find.text('Ajouter un dos'), findsNothing);

      await tester.tap(find.byKey(MobileKeys.tokenModeTab(TokenMode.duplex)));
      verify(() => cubit.setTokenDuplex(true)).called(1);
    });

    testWidgets('AC-5 (FT-048) - Counter', (tester) async {
      final cubit = await _pump(tester, _base);

      await tester.tap(find.byKey(MobileKeys.tokenPlus(_treasureKey)));
      verify(() => cubit.setTokenQty(_treasureKey, 5)).called(1);
      await tester.tap(find.byKey(MobileKeys.tokenMinus(_treasureKey)));
      verify(() => cubit.setTokenQty(_treasureKey, 3)).called(1);
      await tester.tap(find.byKey(MobileKeys.tokenMinus(_foodKey)));
      verifyNever(() => cubit.setTokenQty(_foodKey, any()));
    });

    testWidgets('AC-3 (FT-048) - Loading shows « Détection… »', (tester) async {
      await _pump(
        tester,
        _base.copyWith(
          preview: _preview.copyWith(tokens: const [], tokensLoading: true),
        ),
      );

      expect(find.text('Détection…'), findsOneWidget);
      expect(find.text('Forger 71 cartes'), findsOneWidget);
    });
  });

  group('FT-049 AC-5 — feuille du dos', () {
    testWidgets('AC-5 - Back picker sheet lists choices and applies one', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _base.copyWith(
          preview: _preview.copyWith(
            tokens: [_treasure, _food.copyWith(enabled: true), _clue],
            tokenPins: {_treasureKey: _foodKey},
            backPicker: _treasureKey,
          ),
        ),
      );

      final sheet = find.byKey(MobileKeys.backSheet);
      expect(sheet, findsOneWidget);
      expect(find.text('Au dos de Treasure'), findsOneWidget);
      expect(find.text('Aucun — simple face'), findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Food')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Clue')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.backChoice(_foodKey)),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(MobileKeys.backChoice(_clueKey)));
      verify(() => cubit.setTokenBack(_treasureKey, _clueKey)).called(1);
      await tester.tap(find.byKey(MobileKeys.backSheetNone));
      verify(() => cubit.setTokenBack(_treasureKey, null)).called(1);
      await tester.tapAt(const Offset(200, 60));
      verify(cubit.closeBackPicker).called(3);
    });
  });

  group('FT-049 AC-6 — feuille des impressions sur Jetons', () {
    testWidgets('AC-6 - Printings sheet over the tokens screen', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _base.copyWith(
          preview: _preview.copyWith(
            open: _treasureKey,
            printings: PrintingsLoad.ready,
            catalogs: {
              'o-t': [_printing('tafr', '15'), _printing('tc21', '5')],
            },
          ),
        ),
      );

      final sheet = find.byKey(MobileKeys.sheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Treasure')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(MobileKeys.variantTile(const CardKey('tc21-5'))),
      );
      final captured = verify(() => cubit.selectVariant(captureAny())).captured;
      expect((captured.single as ArtworkVariant).key, const CardKey('tc21-5'));
    });
  });

  group('FT-048 AC-6/7 — pied et Repos', () {
    testWidgets('AC-6 - Forger counts cards and checked tokens', (
      tester,
    ) async {
      final cubit = await _pump(tester, _base);
      when(cubit.forge).thenAnswer((_) async {});

      // Treasure ×4 + Coin ×1 cochés.
      expect(find.text('Forger 71 cartes + 5 jetons'), findsOneWidget);
      expect(
        _isEnabled(tester, find.text('Forger 71 cartes + 5 jetons')),
        isTrue,
      );
      await tester.tap(find.byKey(MobileKeys.tokensForgeButton));
      verify(cubit.forge).called(1);
    });

    testWidgets('AC-7 - Repos row opens the tokens screen', (tester) async {
      final cubit = await _pump(
        tester,
        _base.copyWith(
          phase: ForgePhase.idle,
          preview: null,
          input: const PastedDecklist(
            '1 Kambal, Profiteering Mayor (OTJ) 211\n\n// Jetons\n1 Treasure (TAFR) 15',
          ),
        ),
      );
      when(() => cubit.openPreview(tokens: true)).thenAnswer((_) async {});

      expect(find.text('Depuis la decklist'), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.rowTokens));
      verify(() => cubit.openPreview(tokens: true)).called(1);
    });
  });
}
