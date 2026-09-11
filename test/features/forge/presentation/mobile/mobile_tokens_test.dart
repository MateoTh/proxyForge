import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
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

const _kambalKey = CardKey('otj-211');
const _boltKey = CardKey('sta-42');
const _treasureKey = CardKey('tafr-15');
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
);

final _treasure = PreviewToken(
  card: _card(_treasureKey, 'Treasure', 'tafr', '15', qty: 4),
  kind: CardKind.token,
  enabled: true,
  // `CardKey` redéfinit `==` : pas de set constant.
  creators: {_kambalKey, _boltKey},
);

final _food = PreviewToken(
  card: _card(_foodKey, 'Food', 'tmid', '3', qty: 1),
  kind: CardKind.token,
  enabled: false,
);

final _preview = PreviewState(
  summary: const RunSummary(lineCount: 3, cardCount: 71),
  cards: [
    _card(_kambalKey, 'Kambal, Profiteering Mayor', 'otj', '211'),
    _card(_boltKey, 'Lightning Bolt', 'sta', '42', qty: 4),
  ],
  tokens: [_treasure, _food],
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
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-048 AC-2/3/4 — écran Jetons', () {
    testWidgets('AC-2/3/4 - The tokens screen lists detected tokens', (
      tester,
    ) async {
      final cubit = await _pump(tester, _base);

      // En-tête et section Cartes.
      expect(find.text('Jetons'), findsOneWidget);
      expect(find.text('2 détectés'), findsOneWidget);
      expect(find.text('CARTES'), findsOneWidget);
      expect(find.text('71'), findsOneWidget);
      expect(find.text('Kambal, Profiteering Mayor'), findsOneWidget);
      // La grille de l'Aperçu n'est pas rendue.
      expect(find.text('Aperçu des cartes'), findsNothing);

      // Section Jetons.
      expect(find.text('JETONS'), findsOneWidget);
      expect(find.text('Tout décocher'), findsOneWidget);
      expect(find.text('Treasure'), findsOneWidget);
      expect(
        find.text('Kambal, Profiteering Mayor · Lightning Bolt'),
        findsOneWidget,
      );
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('TMID 3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.tokenCheck(_treasureKey)),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.tokenCheck(_foodKey)),
          matching: find.byIcon(Icons.check),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(MobileKeys.tokenCheck(_foodKey)));
      verify(() => cubit.toggleToken(_foodKey)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokensCheckAll));
      verify(() => cubit.setAllTokens(false)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokensBack));
      verify(cubit.closeTokens).called(1);
    });

    testWidgets('AC-4 - With no token checked the link reads « Tout cocher »', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _base.copyWith(
          preview: _preview.copyWith(
            tokens: [_treasure.copyWith(enabled: false), _food],
          ),
        ),
      );

      expect(find.text('Tout cocher'), findsOneWidget);
      expect(find.text('Tout décocher'), findsNothing);
      await tester.tap(find.byKey(MobileKeys.tokensCheckAll));
      verify(() => cubit.setAllTokens(true)).called(1);
    });

    testWidgets('AC-3 - Loading shows « Détection… » and no row', (
      tester,
    ) async {
      await _pump(
        tester,
        _base.copyWith(
          preview: _preview.copyWith(tokens: const [], tokensLoading: true),
        ),
      );

      expect(find.text('Détection…'), findsOneWidget);
      expect(find.text('Treasure'), findsNothing);
      expect(find.text('Forger 71 cartes'), findsOneWidget);
    });
  });

  group('FT-048 AC-5 — compteur', () {
    testWidgets('AC-5 - Plus and minus change the quantity, minus stops at 1', (
      tester,
    ) async {
      final cubit = await _pump(tester, _base);

      await tester.tap(find.byKey(MobileKeys.tokenPlus(_treasureKey)));
      verify(() => cubit.setTokenQty(_treasureKey, 5)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokenMinus(_treasureKey)));
      verify(() => cubit.setTokenQty(_treasureKey, 3)).called(1);

      await tester.tap(find.byKey(MobileKeys.tokenMinus(_foodKey)));
      verifyNever(() => cubit.setTokenQty(_foodKey, any()));
    });
  });

  group('FT-048 AC-6 — pied', () {
    testWidgets('AC-6 - Forger counts cards and checked tokens', (
      tester,
    ) async {
      final cubit = await _pump(tester, _base);
      when(cubit.forge).thenAnswer((_) async {});

      expect(find.text('Forger 71 cartes + 4 jetons'), findsOneWidget);
      expect(
        _isEnabled(tester, find.text('Forger 71 cartes + 4 jetons')),
        isTrue,
      );
      await tester.tap(find.byKey(MobileKeys.tokensForgeButton));
      verify(cubit.forge).called(1);
    });
  });

  group('FT-048 AC-7 — ligne Jetons de Repos', () {
    testWidgets('AC-7 - Row value follows the section and opens the tokens', (
      tester,
    ) async {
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

    testWidgets('AC-7 - Without a section the row reads « Détection auto »', (
      tester,
    ) async {
      await _pump(
        tester,
        _base.copyWith(phase: ForgePhase.idle, preview: null),
      );

      expect(find.text('Détection auto'), findsOneWidget);
    });
  });
}
