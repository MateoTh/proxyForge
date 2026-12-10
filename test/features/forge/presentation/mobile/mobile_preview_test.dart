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
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/skeleton.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/docs/proxyforge',
  skipUpscale: true,
  print: PrintSettings(paper: PaperSize.a4),
);

final _thumb = Uri.parse('https://cards.scryfall.io/normal/front/x.jpg');

const _kambalKey = CardKey('otj-211');
const _boltKey = CardKey('sta-42');
const _boltOriginal = CardKey('2ed-162');
const _solKey = CardKey('c21-263');

final _kambal = PreviewCard(
  key: _kambalKey,
  originalKey: _kambalKey,
  name: 'Kambal, Profiteering Mayor',
  set: 'otj',
  number: '211',
  qty: 1,
  dfc: false,
  thumbnailUrl: _thumb,
  oracleId: 'oracle-kambal',
);

final _bolt = PreviewCard(
  key: _boltKey,
  originalKey: _boltOriginal,
  name: 'Lightning Bolt',
  set: 'sta',
  number: '42',
  qty: 4,
  dfc: false,
  thumbnailUrl: _thumb,
  oracleId: 'oracle-bolt',
);

/// Sans `oracleId` : pas d'autres impressions connues, tuile inerte.
final _sol = PreviewCard(
  key: _solKey,
  originalKey: _solKey,
  name: 'Sol Ring',
  set: 'c21',
  number: '263',
  qty: 1,
  dfc: false,
  thumbnailUrl: _thumb,
);

Printing _printing(
  String set,
  String number, {
  String? artist,
  List<String> frame = const [],
}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: artist,
  frameEffects: frame,
  releasedAt: DateTime(2021, 4, 23),
  paper: true,
  digital: false,
  thumbnailUrl: _thumb,
  layout: 'normal',
);

final _preview = PreviewState(
  summary: const RunSummary(lineCount: 3, cardCount: 71),
  cards: [_kambal, _bolt, _sol],
);

final _base = ForgeState(
  settings: _settings,
  engine: const EngineUnavailable(),
  cache: sampleCache,
  phase: ForgePhase.preview,
  input: const PastedDecklist('1 Kambal, Profiteering Mayor (OTJ) 211'),
  preview: _preview,
);

ForgeState _withSheet(
  PrintingsLoad load, {
  CardKey? open,
  Map<String, List<Printing>> catalogs = const {},
}) => _base.copyWith(
  preview: _preview.copyWith(
    open: open ?? _boltKey,
    printings: load,
    catalogs: catalogs,
  ),
);

final _boltCatalog = {
  'oracle-bolt': [
    // Ordre Scryfall (ancien → récent) ; rendu inversé (récent d'abord).
    _printing('2ed', '162', artist: 'Christopher Rush'),
    _printing('sta', '42', artist: 'Anato Finnstark', frame: ['inverted']),
  ],
};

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
    // mocktail : `any()` / `captureAny()` sur des types non primitifs.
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

  group('FT-045 AC-1 — grille', () {
    testWidgets('AC-1 - Grid shows the unique cards with badges', (
      tester,
    ) async {
      await _pump(tester, _base);

      expect(find.text('Aperçu des cartes'), findsOneWidget);
      // FT-102 (MB5) : cartes et exemplaires, « Forger », aide courte.
      expect(find.text('3 cartes · 71 exemplaires'), findsOneWidget);
      expect(find.text('Kambal, Profiteering Mayor'), findsOneWidget);
      expect(find.text('Lightning Bolt'), findsOneWidget);
      expect(find.text('Sol Ring'), findsOneWidget);
      expect(find.text('×4'), findsOneWidget);
      expect(find.text('STA 42'), findsOneWidget);
      // FT-049 AC-9 : plus de coche sur la tuile, seul le point la signale.
      expect(find.byKey(MobileKeys.modifiedBadge), findsNothing);
      expect(find.text('Forger'), findsOneWidget);
      expect(find.text('1 carte modifiée'), findsOneWidget);
      expect(find.byKey(MobileKeys.sheet), findsNothing);
    });

    testWidgets('AC-1 - Loading shows skeletons', (tester) async {
      await _pump(
        tester,
        _base.copyWith(
          preview: PreviewState(
            summary: const RunSummary(lineCount: 4, cardCount: 4),
            loading: true,
            skeletonCount: 4,
          ),
        ),
      );

      expect(find.byType(SkeletonTile), findsNWidgets(4));
      expect(find.text('Kambal, Profiteering Mayor'), findsNothing);
      expect(find.text('4 cartes · 4 exemplaires'), findsOneWidget);
    });
  });

  group('FT-045 AC-2 — navigation', () {
    testWidgets('AC-2 - Tapping a card opens its printings', (tester) async {
      final cubit = await _pump(tester, _base);
      when(() => cubit.openCard(any())).thenAnswer((_) async {});

      await tester.tap(find.byKey(MobileKeys.cardTile(_kambalKey)));
      verify(() => cubit.openCard(_kambalKey)).called(1);

      await tester.tap(find.byKey(MobileKeys.cardTile(_solKey)));
      verifyNever(() => cubit.openCard(_solKey));
    });

    testWidgets('AC-2 - The back chevron closes the preview', (tester) async {
      final cubit = await _pump(tester, _base);

      await tester.tap(find.byKey(MobileKeys.backButton));

      verify(cubit.closePreview).called(1);
    });
  });

  group('FT-045 AC-3 — feuille prête', () {
    testWidgets('AC-3 - Ready sheet lists the variants and applies a choice', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _withSheet(PrintingsLoad.ready, catalogs: _boltCatalog),
      );

      final sheet = find.byKey(MobileKeys.sheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Lightning Bolt')),
        findsOneWidget,
      );
      // FT-102 (MB6) : l'aide sous la bande, plus de méta ni de bouton.
      expect(
        find.text('2 impressions · balayez pour voir les autres'),
        findsOneWidget,
      );
      expect(find.text('2ED 162'), findsOneWidget);
      // FT-102 (MB6) : « Sélectionnée » remplace l'artiste de la courante.
      expect(find.text('Anato Finnstark'), findsNothing);
      expect(find.text('Christopher Rush'), findsOneWidget);
      expect(find.text('Cadre inversé'), findsOneWidget);
      expect(find.text('2021'), findsNWidgets(2));
      expect(find.text('Utiliser STA 42'), findsNothing);
      expect(find.byKey(MobileKeys.sheetButton), findsNothing);
      // La courante porte « Sélectionnée » ; l'autre non.
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.variantTile(_boltKey)),
          matching: find.text('Sélectionnée'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.variantTile(_boltOriginal)),
          matching: find.text('Sélectionnée'),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(MobileKeys.variantTile(_boltOriginal)));
      final captured = verify(() => cubit.selectVariant(captureAny())).captured;
      expect((captured.single as ArtworkVariant).key, _boltOriginal);

      // Toucher = choisir : la feuille reste ouverte (FT-102).
      verifyNever(cubit.closeCard);
      await tester.tap(find.byKey(MobileKeys.sheetClose));
      await tester.tapAt(
        const Offset(200, 60),
      ); // scrim, au-dessus de la feuille
      verify(cubit.closeCard).called(2);
    });

    testWidgets('AC-3 (FT-102) - Unmodified card: no Conserver button', (
      tester,
    ) async {
      await _pump(
        tester,
        _withSheet(
          PrintingsLoad.ready,
          open: _kambalKey,
          catalogs: {
            'oracle-kambal': [_printing('otj', '211', artist: 'Someone')],
          },
        ),
      );

      expect(
        find.text('1 impression · balayez pour voir les autres'),
        findsOneWidget,
      );
      expect(find.text('Conserver OTJ 211'), findsNothing);
    });
  });

  group('FT-045 AC-4 — feuille en chargement / en échec', () {
    testWidgets('AC-4 - Loading shows skeletons and the loading meta', (
      tester,
    ) async {
      await _pump(tester, _withSheet(PrintingsLoad.loading));

      expect(find.text('Chargement des impressions…'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.sheet),
          matching: find.byType(SkeletonTile),
        ),
        findsNWidgets(3),
      );
    });

    testWidgets('AC-4 - Failed shows the message and Réessayer', (
      tester,
    ) async {
      final cubit = await _pump(tester, _withSheet(PrintingsLoad.failed));
      when(cubit.retryPrintings).thenAnswer((_) async {});

      expect(find.text('Impressions indisponibles'), findsWidgets);
      await tester.tap(find.byKey(MobileKeys.sheetRetry));

      verify(cubit.retryPrintings).called(1);
    });
  });

  group('FT-045 AC-5 — pied', () {
    testWidgets('AC-5 - Forger runs the pipeline', (tester) async {
      final cubit = await _pump(tester, _base);
      when(cubit.forge).thenAnswer((_) async {});

      expect(_isEnabled(tester, find.text('Forger')), isTrue);
      await tester.tap(find.byKey(MobileKeys.previewForgeButton));

      verify(cubit.forge).called(1);
    });

    testWidgets('AC-5 - Forger is disabled without decklist', (tester) async {
      await _pump(tester, _base.copyWith(input: const NoDecklist()));

      expect(_isEnabled(tester, find.text('Forger')), isFalse);
    });
  });

  group('Répartition des exemplaires (FT-065)', () {
    PreviewCard plains(String key, int qty) {
      final parts = key.split('-');
      return PreviewCard(
        key: CardKey(key),
        originalKey: const CardKey('otj-272'),
        name: 'Plains',
        set: parts[0],
        number: parts[1],
        qty: qty,
        dfc: false,
        thumbnailUrl: _thumb,
        oracleId: 'OP',
      );
    }

    final catalog = {
      'OP': [
        _printing('otj', '272'),
        _printing('blb', '262'),
        _printing('dsk', '272'),
      ],
    };
    ForgeState withCards(
      List<PreviewCard> cards, {
      CardKey? open,
      int? n,
      PreviewUndo? undo,
    }) => _base.copyWith(
      preview: _preview.copyWith(
        cards: cards,
        open: open,
        applyCount: n,
        catalogs: catalog,
        printings: PrintingsLoad.ready,
        undo: undo,
      ),
    );

    testWidgets('AC-6 - A split card is one full-width frame', (tester) async {
      final cubit = await _pump(
        tester,
        withCards([_kambal, plains('otj-272', 5), plains('blb-262', 6)]),
      );
      when(() => cubit.openCard(const CardKey('blb-262')))
          .thenAnswer((_) async {});
      final frame = find.byKey(MobileKeys.cardGroup('OP'));
      expect(frame, findsOneWidget);
      expect(find.text('11 = 5 + 6'), findsOneWidget);
      expect(find.text('Plains'), findsOneWidget);
      expect(
        tester.getSize(frame).width,
        greaterThan(_phone.width - 40),
        reason: 'pleine largeur',
      );
      await tester.tap(find.text('BLB 262'));
      verify(() => cubit.openCard(const CardKey('blb-262'))).called(1);
    });

    testWidgets('AC-6 - The sheet has the counter and its note', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        withCards(
          [_kambal, plains('otj-272', 11)],
          open: const CardKey('otj-272'),
          n: 6,
        ),
      );
      expect(find.text('Appliquer à'), findsOneWidget);
      expect(find.text('sur 11'), findsOneWidget);
      expect(
        find.text(
          'Touchez une impression pour y placer 6 exemplaires ; '
          'les 5 autres gardent OTJ 272.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(MobileKeys.regroupButton), findsNothing);
      await tester.tap(find.byKey(MobileKeys.applyPlus));
      verify(() => cubit.setApplyCount(7)).called(1);
    });

    testWidgets('AC-6 - Split card: regroup, then undo message', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        withCards(
          [_kambal, plains('otj-272', 5), plains('blb-262', 6)],
          open: const CardKey('otj-272'),
          undo: PreviewUndo(
            kind: PreviewUndoKind.regrouped,
            name: 'Plains',
            qty: 11,
            code: 'OTJ 272',
            previousText: '',
            previous: _preview,
          ),
        ),
      );
      expect(find.text('Plains regroupé : 11 × OTJ 272'), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.regroupButton));
      verify(cubit.regroupOpen).called(1);
      await tester.tap(find.byKey(MobileKeys.undoButton));
      verify(cubit.undoPreview).called(1);
    });
  });
}
