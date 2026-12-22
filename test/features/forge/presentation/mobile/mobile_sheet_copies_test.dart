import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

/// FT-126 : la feuille mobile du choix des arts (AC-3 à AC-8, AC-10, AC-11).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

class _FakeVariant extends Fake implements ArtworkVariant {}

PreviewCard _plains(String key, int qty) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: const CardKey('otj-272'),
    name: 'Plains',
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    identity: 'OP',
  );
}

Printing _printing(String set, String number, String artist) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Plains',
  printedName: null,
  artist: artist,
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

final _catalog = {
  'OP': [
    _printing('dsk', '272', 'Dan Mumford'),
    _printing('blb', '262', 'Carlos Palma Cruchaga'),
    _printing('otj', '272', 'Salvatorre Zee Yazzie'),
  ],
};

/// Plains : 8 × OTJ 272 puis 3 × BLB 262 ; l'exemplaire 8 (OTJ) ouvert.
PreviewState _open({
  List<PreviewCard>? cards,
  CopyRef? copy = const CopyRef('OP', 7),
  PrintingsLoad printings = PrintingsLoad.ready,
  ArtFilters filters = ArtFilters.none,
}) => PreviewState(
  summary: const RunSummary(lineCount: 2, cardCount: 11),
  cards: cards ?? [_plains('otj-272', 8), _plains('blb-262', 3)],
  open: const CardKey('otj-272'),
  openCopy: copy,
  printings: printings,
  catalogs: _catalog,
  filters: filters,
);

ForgeState _state(
  PreviewState preview, {
  Set<ArtCategory> collapsed = const {},
}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: preview,
      collapsed: collapsed,
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(390, 844),
  bool web = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCopy(any(), any())).thenAnswer((_) async {});
  when(() => cubit.setGroupLanguage(any())).thenAnswer((_) async {});
  when(cubit.retryPrintings).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: fakeThumbnail,
          isWeb: web,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Finder _inBody(Finder f) =>
    find.descendant(of: find.byKey(MobileKeys.sheetBody), matching: f);

/// La partie qui défile construit ses rangées à la demande : on la fait
/// défiler jusqu'à [f].
Future<void> _show(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    120,
    scrollable: find
        .descendant(
          of: find.byKey(MobileKeys.sheetBody),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump();
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeVariant());
    registerFallbackValue(const CopyArt());
    registerFallbackValue(ArtCategory.printings);
    registerFallbackValue(CardLanguage.en);
  });

  group('FT-126 AC-3 — haut fixe', () {
    testWidgets('Name, « Exemplaire 8 / 11 », the copies row, filters', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(_open()));
      expect(find.byKey(MobileKeys.sheet), findsOneWidget);
      expect(
        find.text(mobileCopyNav(8, 11), findRichText: true),
        findsOneWidget,
      );
      expect(find.text(mobileCopyHint), findsOneWidget);
      for (var i = 0; i < 11; i++) {
        expect(find.byKey(MobileKeys.sheetCopy(i)), findsOneWidget);
      }
      expect(find.byKey(ForgeKeys.filterBar), findsOneWidget);
      expect(find.text('3 impressions'), findsOneWidget);
      // Le haut ne défile pas.
      expect(_inBody(find.byKey(MobileKeys.sheetCopies)), findsNothing);
      expect(_inBody(find.byKey(ForgeKeys.filterBar)), findsNothing);
      await tester.tap(find.byKey(MobileKeys.sheetCopy(2)));
      verify(() => cubit.openCopy('OP', 2)).called(1);
    });

    testWidgets('One copy: no copies row, no « Déjà appliqués », no button', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(_open(cards: [_plains('otj-272', 1)], copy: null)),
      );
      expect(find.byKey(MobileKeys.sheetCopies), findsNothing);
      expect(find.byKey(MobileKeys.sheetApplyAll), findsNothing);
      expect(
        find.byKey(MobileKeys.sheetCategory(ArtCategory.applied)),
        findsNothing,
      );
      expect(find.byKey(MobileKeys.sheetThisCopy), findsOneWidget);
    });
  });

  group('FT-126 AC-4 — partie qui défile', () {
    testWidgets('Language, this copy + import, applied, printings in 3', (
      tester,
    ) async {
      // FT-134 : la ligne « Exemplaires » (61) prend de la hauteur ; un
      // écran plus haut garde la partie qui défile entière à l'écran.
      await _pump(tester, _state(_open()), size: const Size(390, 960));
      final language = _inBody(find.byKey(MobileKeys.sheetLanguage));
      final thisCopy = _inBody(find.byKey(MobileKeys.sheetThisCopy));
      final import = _inBody(find.byKey(MobileKeys.importDesign));
      final applied = _inBody(
        find.byKey(MobileKeys.sheetCategory(ArtCategory.applied)),
      );
      final printings = _inBody(
        find.byKey(MobileKeys.sheetCategory(ArtCategory.printings)),
      );
      for (final f in [language, thisCopy, import, applied, printings]) {
        expect(f, findsOneWidget);
      }
      double top(Finder f) => tester.getTopLeft(f).dy;
      expect(top(language), lessThan(top(thisCopy)));
      expect(top(thisCopy), lessThan(top(applied)));
      expect(top(applied), lessThan(top(printings)));
      // Impressions : grille de 3.
      final tiles = [
        for (final k in ['dsk-272', 'blb-262', 'otj-272'])
          find.byKey(MobileKeys.variantTile(CardKey(k))),
      ];
      await _show(tester, tiles.first);
      final a = tester.getRect(tiles[0]);
      final c = tester.getRect(tiles[2]);
      expect(c.top, closeTo(a.top, 1), reason: 'même rangée');
      expect(a.width, closeTo((358 - 2 * 12) / 3, 2));
    });

    testWidgets('A collapsed category keeps only its title', (tester) async {
      // FT-134 : la ligne « Exemplaires » (61) prend de la hauteur ; un
      // écran plus haut garde la partie qui défile entière à l'écran.
      final cubit = await _pump(
        tester,
        _state(_open(), collapsed: {ArtCategory.printings}),
        size: const Size(390, 960),
      );
      expect(
        find.byKey(MobileKeys.sheetCategory(ArtCategory.printings)),
        findsOneWidget,
      );
      expect(
        find.byKey(MobileKeys.variantTile(const CardKey('dsk-272'))),
        findsNothing,
      );
      await _show(
        tester,
        find.byKey(MobileKeys.sheetCategory(ArtCategory.applied)),
      );
      await tester.tap(
        find.byKey(MobileKeys.sheetCategory(ArtCategory.applied)),
      );
      verify(() => cubit.toggleCategory(ArtCategory.applied)).called(1);
    });
  });

  group('FT-126 AC-5 — choix', () {
    testWidgets('A printing or an applied art changes the open copy', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(_open()));
      final dsk = find.byKey(MobileKeys.variantTile(const CardKey('dsk-272')));
      await _show(tester, dsk);
      await tester.tap(dsk);
      final picked =
          verify(() => cubit.selectVariant(captureAny())).captured.single
              as ArtworkVariant;
      expect(picked.key, const CardKey('dsk-272'));
      final applied = find.byKey(MobileKeys.sheetApplied(0));
      await _show(tester, applied);
      await tester.tap(applied);
      verify(() => cubit.applyArtToCopy(any())).called(1);
    });
  });

  group('FT-126 AC-6 — « Appliquer aux N exemplaires »', () {
    testWidgets('Fixed at the bottom; applies to all', (tester) async {
      final cubit = await _pump(tester, _state(_open()));
      final button = find.byKey(MobileKeys.sheetApplyAll);
      expect(button, findsOneWidget);
      expect(_inBody(button), findsNothing);
      expect(
        find.descendant(of: button, matching: find.text(applyAllLabel(11))),
        findsOneWidget,
      );
      expect(
        tester.getBottomLeft(button).dy,
        greaterThan(tester.getBottomLeft(find.byKey(MobileKeys.sheetBody)).dy),
      );
      await tester.tap(button);
      verify(cubit.applyToAllCopies).called(1);
    });

    testWidgets('Disabled when every copy wears the same art', (tester) async {
      final cubit = await _pump(
        tester,
        _state(_open(cards: [_plains('otj-272', 11)])),
      );
      await tester.tap(find.byKey(MobileKeys.sheetApplyAll));
      verifyNever(cubit.applyToAllCopies);
    });

    testWidgets('« Annuler » sits above the button', (tester) async {
      final preview = _open();
      await _pump(
        tester,
        _state(
          preview.copyWith(
            undo: PreviewUndo(
              kind: PreviewUndoKind.appliedToAll,
              name: 'Plains',
              qty: 11,
              code: 'OTJ 272',
              previousText: '…',
              previous: preview,
            ),
          ),
        ),
      );
      // FT-128 (MA8) : la place du bandeau, une fois monté (200 ms).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final undo = tester.getRect(find.byKey(MobileKeys.undoButton));
      final button = tester.getRect(find.byKey(MobileKeys.sheetApplyAll));
      expect(undo.bottom, lessThanOrEqualTo(button.top));
    });
  });

  group('FT-126 AC-7 — hauteur', () {
    testWidgets('Screen height − 143', (tester) async {
      await _pump(tester, _state(_open()));
      expect(tester.getSize(find.byKey(MobileKeys.sheet)).height, 701);
    });

    testWidgets('360 × 640: 497, the middle scrolls', (tester) async {
      await _pump(tester, _state(_open()), size: const Size(360, 640));
      expect(tester.getSize(find.byKey(MobileKeys.sheet)).height, 497);
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.sheetBody),
          matching: find.byType(Scrollable),
        ),
        findsWidgets,
      );
    });
  });

  group('FT-126 AC-8 — états', () {
    testWidgets('Loading, unavailable with retry, no result', (tester) async {
      // FT-134 : la ligne « Exemplaires » (61) prend de la hauteur ; un
      // écran plus haut garde la partie qui défile entière à l'écran.
      await _pump(
        tester,
        _state(_open(printings: PrintingsLoad.loading)),
        size: const Size(390, 960),
      );
      expect(_inBody(find.text(printingsLoadingMeta)), findsOneWidget);

      final cubit = await _pump(
        tester,
        _state(_open(printings: PrintingsLoad.failed)),
      );
      final retry = find.byKey(MobileKeys.sheetRetry);
      await _show(tester, retry);
      await tester.tap(retry);
      verify(cubit.retryPrintings).called(1);

      await _pump(
        tester,
        _state(_open(filters: const ArtFilters(artist: 'Nobody'))),
      );
      expect(_inBody(find.byKey(ForgeKeys.filtersEmpty)), findsOneWidget);
    });
  });

  group('FT-126 AC-10 — retraits', () {
    testWidgets('No « Appliquer à n sur N », no « Tout regrouper »', (
      tester,
    ) async {
      await _pump(tester, _state(_open()));
      expect(find.text('Appliquer à'), findsNothing);
      expect(find.textContaining('sur 11'), findsNothing);
      expect(find.text('Tout regrouper'), findsNothing);
      expect(find.textContaining('Faites défiler'), findsNothing);
    });
  });

  group('FT-126 AC-11 — web étroit', () {
    testWidgets('Same sheet at 390 on the web', (tester) async {
      await _pump(tester, _state(_open()), web: true);
      expect(find.byKey(MobileKeys.sheetCopies), findsOneWidget);
      expect(find.byKey(MobileKeys.sheetApplyAll), findsOneWidget);
      expect(find.byKey(ForgeKeys.filterBar), findsOneWidget);
    });
  });
}
