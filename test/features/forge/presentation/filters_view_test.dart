import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printings_panel.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-124 : la ligne de filtres, les listes, l'état vide, les hauteurs
/// (AC-4 à AC-10).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

class _FakeVariant extends Fake implements ArtworkVariant {}

PreviewCard _card(
  String key,
  String name, {
  int qty = 1,
  String? oracle,
  String? original,
  bool dfc = false,
}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(original ?? key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: dfc,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    backThumbnailUrl: dfc ? Uri.parse('https://c/normal/$key-b.jpg') : null,
    identity: oracle ?? 'O-$key',
  );
}

PreviewCard _plains(String key, int qty) =>
    _card(key, 'Plains', qty: qty, oracle: 'OP', original: 'otj-272');

ForgeState _state(PreviewState preview) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: preview,
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(1280, 720),
  Stream<ForgeState>? stream,
  GameId game = GameId.magic,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(
    cubit,
    stream ?? const Stream<ForgeState>.empty(),
    initialState: state,
  );
  when(() => cubit.openCopy(any(), any())).thenAnswer((_) async {});
  when(() => cubit.retryPrintings()).thenAnswer((_) async {});
  when(() => cubit.stepCopy(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      builder: (context, child) => GameScope(
        game: game,
        games: const [GameId.magic],
        onSelect: (_) {},
        child: child!,
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

/// Les douze Plains de la maquette (`.md`, « Données d'exemple »).
Printing _pl(
  String set,
  String number,
  String setName,
  String artist, {
  bool full = false,
  int month = 9,
}) => Printing(
  set: set,
  setName: setName,
  number: number,
  lang: 'en',
  name: 'Plains',
  printedName: null,
  artist: artist,
  frameEffects: const [],
  releasedAt: DateTime(2024, month),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
  fullArt: full,
);

final _twelve = [
  _pl('dsk', '278', 'Duskmourn', 'Josu Hernaiz'),
  _pl('dsk', '277', 'Duskmourn', 'Marco Gorlei'),
  _pl('dsk', '272', 'Duskmourn', 'Dan Mumford', full: true),
  _pl('blb', '370', 'Bloomburrow', 'Julian Kok Joon Wen', month: 8),
  _pl('blb', '369', 'Bloomburrow', 'Piotr Dura', month: 8),
  _pl(
    'blb',
    '265',
    'Bloomburrow',
    'Carlos Palma Cruchaga',
    full: true,
    month: 8,
  ),
  _pl(
    'blb',
    '264',
    'Bloomburrow',
    'Carlos Palma Cruchaga',
    full: true,
    month: 8,
  ),
  _pl(
    'blb',
    '263',
    'Bloomburrow',
    'Carlos Palma Cruchaga',
    full: true,
    month: 8,
  ),
  _pl(
    'blb',
    '262',
    'Bloomburrow',
    'Carlos Palma Cruchaga',
    full: true,
    month: 8,
  ),
  _pl('otj', '278', 'Outlaws of Thunder Junction', 'Adam Paquette', month: 4),
  _pl(
    'otj',
    '277',
    'Outlaws of Thunder Junction',
    'Sergey Glushakov',
    month: 4,
  ),
  _pl(
    'otj',
    '272',
    'Outlaws of Thunder Junction',
    'Salvatorre Zee Yazzie',
    full: true,
    month: 4,
  ),
];

/// Plains 4 × BLB 262, 3 × DSK 272, 4 × OTJ 272 ; exemplaire 8 (OTJ 272)
/// ouvert, comme la maquette.
ForgeState _plainsOpen({
  ArtFilters filters = ArtFilters.none,
  List<Printing>? catalog,
}) => _state(
  PreviewState(
    summary: const RunSummary(lineCount: 3, cardCount: 11),
    cards: [
      _plains('blb-262', 4),
      _plains('dsk-272', 3),
      _plains('otj-272', 4),
    ],
    open: const CardKey('otj-272'),
    openCopy: const CopyRef('OP', 7),
    // Scryfall rend les impressions de la plus ancienne à la plus récente.
    catalogs: {'OP': (catalog ?? _twelve).reversed.toList()},
    printings: PrintingsLoad.ready,
    filters: filters,
  ),
);

Finder _inBar(Finder f) =>
    find.descendant(of: find.byKey(ForgeKeys.filterBar), matching: f);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeVariant());
    registerFallbackValue(const CopyRef('x', 0));
  });

  group('FT-124 AC-4 — la ligne', () {
    testWidgets('Magic: checkbox, Extension, Artiste, count', (tester) async {
      await _pump(tester, _plainsOpen());
      expect(find.byKey(ForgeKeys.filterBar), findsOneWidget);
      expect(_inBar(find.text('Pleine illustration')), findsOneWidget);
      expect(_inBar(find.text('Extension')), findsOneWidget);
      expect(_inBar(find.text('Artiste')), findsOneWidget);
      expect(_inBar(find.text('12 impressions')), findsOneWidget);
      expect(find.byKey(ForgeKeys.filterClearAll), findsNothing);
    });

    testWidgets('Pokémon: « Illustrateur », no full-art checkbox', (
      tester,
    ) async {
      final catalog = [
        for (final p in _twelve) _pl(p.set, p.number, p.setName, p.artist!),
      ];
      await _pump(tester, _plainsOpen(catalog: catalog), game: GameId.pokemon);
      expect(_inBar(find.text('Illustrateur')), findsOneWidget);
      expect(_inBar(find.text('Artiste')), findsNothing);
      expect(find.byKey(ForgeKeys.filterFullArt), findsNothing);
    });

    testWidgets('Yu-Gi-Oh!-like data: only the count', (tester) async {
      final catalog = [
        for (var i = 1; i <= 3; i++)
          Printing(
            set: 'otj',
            setName: '',
            number: '27$i',
            lang: 'en',
            name: 'Plains',
            printedName: null,
            artist: null,
            frameEffects: const [],
            releasedAt: Printing.undated,
            paper: true,
            digital: false,
            thumbnailUrl: Uri.parse('https://c/normal/$i.jpg'),
            layout: 'normal',
          ),
      ];
      await _pump(tester, _plainsOpen(catalog: catalog));
      expect(find.byKey(ForgeKeys.filterFullArt), findsNothing);
      expect(find.byKey(ForgeKeys.filterSet), findsNothing);
      expect(find.byKey(ForgeKeys.filterArtist), findsNothing);
      expect(_inBar(find.text('3 impressions')), findsOneWidget);
    });

    testWidgets('One printing: no filter, « 1 impression »', (tester) async {
      await _pump(tester, _plainsOpen(catalog: [_twelve.last]));
      expect(find.byKey(ForgeKeys.filterFullArt), findsNothing);
      expect(find.byKey(ForgeKeys.filterSet), findsNothing);
      expect(_inBar(find.text('1 impression')), findsOneWidget);
    });
  });

  group('FT-124 AC-5 — filtres actifs', () {
    testWidgets('Active chips, count, clear one, clear all, checkbox', (
      tester,
    ) async {
      // FT-134 : la ligne porte aussi « Exemplaires », le compteur et
      // « Retirer du deck » ; avec la police des tests (une lettre = 14 px)
      // les filtres actifs défileraient à 1280.
      final cubit = await _pump(
        tester,
        _plainsOpen(
          filters: const ArtFilters(set: 'dsk', artist: 'Dan Mumford'),
        ),
        size: const Size(1600, 720),
      );
      expect(_inBar(find.text('Extension : DSK')), findsOneWidget);
      expect(_inBar(find.text('Dan Mumford')), findsOneWidget);
      expect(_inBar(find.text('1 impression sur 12')), findsOneWidget);
      expect(find.bySemanticsLabel('Retirer ce filtre'), findsNWidgets(2));
      // Les filtres défilent quand la ligne est pleine : chacun est amené à
      // l'écran avant d'être touché.
      Future<void> tap(Key key) async {
        await tester.ensureVisible(find.byKey(key));
        await tester.pump();
        await tester.tap(find.byKey(key));
      }

      await tap(ForgeKeys.filterSetClear);
      verify(() => cubit.setSetFilter(null)).called(1);
      await tap(ForgeKeys.filterArtistClear);
      verify(() => cubit.setArtistFilter(null)).called(1);
      await tap(ForgeKeys.filterClearAll);
      verify(cubit.clearFilters).called(1);
      await tap(ForgeKeys.filterFullArt);
      verify(() => cubit.setFullArtFilter(true)).called(1);
    });
  });

  group('FT-124 AC-6 — listes', () {
    testWidgets('Sets newest first, active marked, pick closes', (
      tester,
    ) async {
      final cubit = await _pump(tester, _plainsOpen());
      await tester.tap(find.byKey(ForgeKeys.filterSet));
      await tester.pump();
      expect(find.byKey(ForgeKeys.filterList), findsOneWidget);
      expect(find.byKey(ForgeKeys.filterSearch), findsNothing);
      final ys = [
        for (final t in [
          'DSK · Duskmourn',
          'BLB · Bloomburrow',
          'OTJ · Outlaws of Thunder Junction',
        ])
          tester.getTopLeft(find.text(t)).dy,
      ];
      expect(ys, orderedEquals([...ys]..sort()));
      await tester.tap(find.byKey(ForgeKeys.filterOption('dsk')));
      await tester.pump();
      verify(() => cubit.setSetFilter('dsk')).called(1);
      expect(find.byKey(ForgeKeys.filterList), findsNothing);
    });

    testWidgets('More than ten artists: a search field', (tester) async {
      final catalog = [
        for (var i = 0; i < 12; i++)
          _pl(
            's$i',
            '$i',
            'Set $i',
            i == 3
                ? 'Carlos Palma Cruchaga'
                : 'Artist ${String.fromCharCode(65 + i)}',
          ),
      ];
      final cubit = await _pump(tester, _plainsOpen(catalog: catalog));
      await tester.tap(find.byKey(ForgeKeys.filterArtist));
      await tester.pump();
      expect(find.byKey(ForgeKeys.filterSearch), findsOneWidget);
      expect(find.text('Rechercher un artiste'), findsOneWidget);
      await tester.enterText(find.byKey(ForgeKeys.filterSearch), 'carl');
      await tester.pump();
      expect(
        find.byKey(ForgeKeys.filterOption('Carlos Palma Cruchaga')),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.filterOption('Artist A')), findsNothing);
      await tester.tap(
        find.byKey(ForgeKeys.filterOption('Carlos Palma Cruchaga')),
      );
      verify(() => cubit.setArtistFilter('Carlos Palma Cruchaga')).called(1);
    });

    testWidgets('Escape closes the list, not the panel', (tester) async {
      // FT-134 : voir « Active chips » (police des tests).
      final cubit = await _pump(
        tester,
        _plainsOpen(),
        size: const Size(1600, 720),
      );
      await tester.tap(find.byKey(ForgeKeys.filterArtist));
      await tester.pump();
      expect(find.byKey(ForgeKeys.filterList), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(ForgeKeys.filterList), findsNothing);
      verifyNever(cubit.closeCard);
    });
  });

  group('FT-124 AC-7 — catégories', () {
    testWidgets('Only « Impressions » is filtered', (tester) async {
      await _pump(tester, _plainsOpen(filters: const ArtFilters(set: 'dsk')));
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.thisCopy),
          matching: find.text('OTJ 272'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.appliedArt(0)), findsOneWidget);
      expect(find.byKey(ForgeKeys.appliedArt(1)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.categoryToggle(ArtCategory.printings)),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('printing-blb-262')), findsNothing);
    });
  });

  group('FT-124 AC-8 — état vide', () {
    testWidgets('Two filters: message, « Retirer les filtres »', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _plainsOpen(
          filters: const ArtFilters(set: 'otj', artist: 'Dan Mumford'),
        ),
      );
      expect(find.text('Aucune impression ne correspond'), findsOneWidget);
      expect(
        find.text('Aucune impression de Plains ne réunit ces 2 filtres.'),
        findsOneWidget,
      );
      expect(_inBar(find.text('0 impression sur 12')), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.filtersEmptyClear));
      verify(cubit.clearFilters).called(1);
    });

    testWidgets('One filter: singular message', (tester) async {
      await _pump(
        tester,
        _plainsOpen(filters: const ArtFilters(artist: 'Nobody')),
      );
      expect(
        find.text('Aucune impression de Plains ne correspond à ce filtre.'),
        findsOneWidget,
      );
    });

    testWidgets('Empty catalogue without filter: no « Impressions »', (
      tester,
    ) async {
      await _pump(tester, _plainsOpen(catalog: const []));
      expect(
        find.byKey(
          ForgeKeys.category(ArtCategory.printings),
          skipOffstage: false,
        ),
        findsNothing,
      );
      expect(find.byKey(ForgeKeys.thisCopy), findsOneWidget);
    });
  });

  group('FT-124 AC-9 — hauteurs', () {
    for (final (size, height, image) in const [
      (Size(1280, 720), 404.0, Size(136, 190)),
      (Size(960, 720), 404.0, Size(136, 190)),
      (Size(960, 680), 354.0, Size(100, 140)),
      (Size(800, 600), 354.0, Size(100, 140)),
    ]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()}: $height', (
        tester,
      ) async {
        await _pump(tester, _plainsOpen(), size: size);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height,
          height,
        );
        expect(
          tester.getSize(
            find.byKey(ForgeKeys.printingImage(const CardKey('dsk-278'))),
          ),
          image,
        );
      });
    }

    test('Compact under 720 px high', () {
      expect(PrintingsPanel.compactFor(const Size(1280, 720)), isFalse);
      expect(PrintingsPanel.compactFor(const Size(1280, 719)), isTrue);
    });
  });

  group('FT-124 AC-10 — étiquette', () {
    testWidgets('A full_art printing shows « Pleine illustration »', (
      tester,
    ) async {
      await _pump(tester, _plainsOpen(), size: const Size(1600, 720));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('printing-dsk-272')),
          matching: find.text('Pleine illustration'),
        ),
        findsOneWidget,
      );
    });
  });
}
