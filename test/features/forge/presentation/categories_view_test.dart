import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printing_tile.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printings_panel.dart';
import 'package:proxyforge/features/forge/presentation/widgets/skeleton.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-123 : le panneau en catégories (AC-6 à AC-11).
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

final _alter = Design(
  id: 'a1',
  name: 'Bolt alter',
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '/designs/a1-front.png',
  size: const ImageSize(644, 900),
);

Printing _printing(String set, String number) => Printing(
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

final _catalog = {
  'OP': [
    _printing('otj', '272'),
    _printing('blb', '262'),
    _printing('dsk', '272'),
    _printing('dsk', '277'),
  ],
};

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

PreviewState _preview(
  List<PreviewCard> cards, {
  CopyRef? openCopy,
  CardKey? open,
  PreviewUndo? undo,
}) => PreviewState(
  summary: const RunSummary(lineCount: 2, cardCount: 12),
  cards: cards,
  open: open,
  openCopy: openCopy,
  catalogs: _catalog,
  printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
  undo: undo,
);

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(1280, 720),
  Stream<ForgeState>? stream,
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
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

/// Plains 4 × BLB 262, 3 × DSK 272, 4 × OTJ 272, exemplaire 1 ouvert.
PreviewState _three({
  PrintingsLoad printings = PrintingsLoad.ready,
  Map<String, List<Printing>>? catalog,
}) => PreviewState(
  summary: const RunSummary(lineCount: 3, cardCount: 11),
  cards: [_plains('blb-262', 4), _plains('dsk-272', 3), _plains('otj-272', 4)],
  open: const CardKey('blb-262'),
  openCopy: const CopyRef('OP', 0),
  catalogs: catalog ?? _catalog,
  printings: printings,
);

PreviewCard _plainsFr(int qty) => PreviewCard(
  key: const CardKey('otj-272~fr'),
  originalKey: const CardKey('otj-272'),
  name: 'Plains',
  set: 'otj',
  number: '272',
  qty: qty,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/normal/otj-272-fr.jpg'),
  identity: 'OP',
  lang: CardLanguage.fr,
  explicitLang: CardLanguage.fr,
);

Finder _in(ArtCategory c, Finder f) =>
    find.descendant(of: find.byKey(ForgeKeys.category(c)), matching: f);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeVariant());
    registerFallbackValue(const CopyRef('x', 0));
    registerFallbackValue(const CopyArt());
    registerFallbackValue(ArtCategory.printings);
  });

  group('FT-123 AC-6 — la bande en catégories', () {
    testWidgets('Titles in order, empty categories absent', (tester) async {
      await _pump(tester, _state(_three()));
      expect(find.byKey(ForgeKeys.thisCopy), findsOneWidget);
      expect(find.text('Cet exemplaire'), findsOneWidget);
      expect(find.text('Déjà appliqués'), findsOneWidget);
      expect(find.text('Impressions'), findsOneWidget);
      // Aucun design pour Plains : pas de catégorie.
      expect(find.byKey(ForgeKeys.category(ArtCategory.designs)), findsNothing);
      expect(find.byKey(ForgeKeys.importDesign), findsOneWidget);
      double x(Finder f) => tester.getTopLeft(f).dx;
      final thisCopy = x(find.byKey(ForgeKeys.thisCopy));
      final import = x(find.byKey(ForgeKeys.importDesign));
      final applied = x(find.byKey(ForgeKeys.category(ArtCategory.applied)));
      expect(thisCopy, lessThan(import));
      expect(import, lessThan(applied));
      // « Impressions » commence après « Déjà appliqués » (hors écran ou non).
      final printings = find.byKey(
        ForgeKeys.category(ArtCategory.printings),
        skipOffstage: false,
      );
      expect(printings, findsOneWidget);
    });

    testWidgets(
      '« Sélectionnée » in Cet exemplaire and on its printing, no ×n',
      (tester) async {
        await _pump(tester, _state(_three()));
        expect(
          find.descendant(
            of: find.byKey(ForgeKeys.thisCopy),
            matching: find.text('Sélectionnée'),
          ),
          findsOneWidget,
        );
        expect(
          _in(ArtCategory.printings, find.text('Sélectionnée')),
          findsOneWidget,
        );
        expect(_in(ArtCategory.printings, find.text('×4')), findsNothing);
        expect(_in(ArtCategory.printings, find.text('×3')), findsNothing);
        expect(find.byKey(ForgeKeys.printingsSeparator), findsNothing);
      },
    );

    testWidgets('Printings in catalogue order', (tester) async {
      await _pump(tester, _state(_three()), size: const Size(1600, 720));
      // L'ordre du catalogue est celui de `openVariants` ; l'impression de
      // l'exemplaire ouvert (BLB 262) n'est pas mise en tête.
      final catalogue = [for (final v in _three().openVariants!) v.key.value];
      expect(catalogue.first, isNot('blb-262'));
      final xs = [
        for (final k in catalogue)
          tester
              .getTopLeft(
                find.byKey(ValueKey('printing-$k'), skipOffstage: false),
              )
              .dx,
      ];
      expect(xs, orderedEquals([...xs]..sort()));
    });

    testWidgets('A card in one copy: no « Déjà appliqués »', (tester) async {
      await _pump(
        tester,
        _state(
          PreviewState(
            summary: const RunSummary(lineCount: 1, cardCount: 1),
            cards: [_plains('otj-272', 1)],
            open: const CardKey('otj-272'),
            catalogs: _catalog,
            printings: PrintingsLoad.ready,
          ),
        ),
      );
      expect(find.byKey(ForgeKeys.thisCopy), findsOneWidget);
      expect(find.text('Déjà appliqués'), findsNothing);
      expect(find.text('Impressions'), findsOneWidget);
    });

    testWidgets('Designs perso: a category, « Aux 4 » on hover', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_card('2ed-162', 'Lightning Bolt', qty: 4, oracle: 'OB')],
            open: const CardKey('2ed-162'),
            openCopy: const CopyRef('OB', 1),
          ).copyWith(designs: DesignLibrary([_alter])),
        ),
      );
      final tile = find.byKey(ForgeKeys.designTile('a1'));
      expect(_in(ArtCategory.designs, tile), findsOneWidget);
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: tester.getCenter(tile));
      await tester.pump();
      expect(_in(ArtCategory.designs, find.text('Aux 4')), findsOneWidget);
      await tester.tap(_in(ArtCategory.designs, find.text('Aux 4')));
      verify(() => cubit.applyDesignToAll(_alter)).called(1);
      await gesture.removePointer();
    });
  });

  group('FT-123 AC-7 — « Déjà appliqués »', () {
    testWidgets('Counts, no « Aux N », a click gives the exact art', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(_three()));
      expect(
        _in(ArtCategory.applied, find.text('3 exemplaires')),
        findsOneWidget,
      );
      expect(
        _in(ArtCategory.applied, find.text('4 exemplaires')),
        findsOneWidget,
      );
      expect(
        _in(ArtCategory.applied, find.text('aux autres exemplaires')),
        findsOneWidget,
      );
      final first = find.byKey(ForgeKeys.appliedArt(0));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: tester.getCenter(first));
      await tester.pump();
      expect(
        _in(ArtCategory.applied, find.textContaining('Aux')),
        findsNothing,
      );
      await gesture.removePointer();
      await tester.tap(first);
      verify(
        () => cubit.applyArtToCopy(const CopyArt(print: CardKey('dsk-272'))),
      ).called(1);
    });

    testWidgets('An explicit language is shown and given back', (tester) async {
      final cubit = await _pump(
        tester,
        _state(
          PreviewState(
            summary: const RunSummary(lineCount: 2, cardCount: 4),
            cards: [_plains('blb-262', 2), _plainsFr(2)],
            open: const CardKey('blb-262'),
            openCopy: const CopyRef('OP', 0),
            catalogs: _catalog,
            printings: PrintingsLoad.ready,
          ),
        ),
      );
      expect(_in(ArtCategory.applied, find.text('FR')), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.appliedArt(0)));
      verify(
        () => cubit.applyArtToCopy(
          const CopyArt(print: CardKey('otj-272'), lang: CardLanguage.fr),
        ),
      ).called(1);
    });
  });

  group('FT-123 AC-8 — repli', () {
    testWidgets('Collapsed: 36 wide, title and count kept, neighbours touch', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_three())
            .copyWith(collapsed: {ArtCategory.applied, ArtCategory.printings}),
      );
      final applied = find.byKey(ForgeKeys.category(ArtCategory.applied));
      final printings = find.byKey(ForgeKeys.category(ArtCategory.printings));
      expect(tester.getSize(applied).width, 36);
      expect(tester.getSize(printings).width, 36);
      expect(
        tester.getTopLeft(printings).dx - tester.getTopRight(applied).dx,
        1,
      );
      expect(find.text('Déjà appliqués'), findsOneWidget);
      expect(_in(ArtCategory.applied, find.text('2')), findsOneWidget);
      expect(_in(ArtCategory.printings, find.text('4')), findsOneWidget);
      expect(find.byType(PrintingTile), findsNothing);
      expect(find.bySemanticsLabel('Déplier Déjà appliqués'), findsOneWidget);
      await tester.tap(
        find.byKey(ForgeKeys.categoryToggle(ArtCategory.applied)),
      );
      verify(() => cubit.toggleCategory(ArtCategory.applied)).called(1);
    });

    testWidgets('Open: « Replier » toggles', (tester) async {
      final cubit = await _pump(tester, _state(_three()));
      expect(find.bySemanticsLabel('Replier Impressions'), findsOneWidget);
      await tester.tap(
        find.byKey(ForgeKeys.categoryToggle(ArtCategory.printings)),
      );
      verify(() => cubit.toggleCategory(ArtCategory.printings)).called(1);
    });
  });

  group('FT-123 AC-9 — chargement et indisponible', () {
    testWidgets(
      'Loading: this copy and applied shown, skeletons in printings',
      (tester) async {
        await _pump(
          tester,
          _state(_three(printings: PrintingsLoad.loading, catalog: const {})),
        );
        expect(find.byKey(ForgeKeys.thisCopy), findsOneWidget);
        expect(find.text('Déjà appliqués'), findsOneWidget);
        expect(
          _in(ArtCategory.printings, find.text('chargement…')),
          findsOneWidget,
        );
        expect(
          _in(ArtCategory.printings, find.byType(SkeletonTile)),
          findsWidgets,
        );
      },
    );

    testWidgets('Failed: message and Réessayer inside printings', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_three(printings: PrintingsLoad.failed, catalog: const {})),
      );
      expect(find.byKey(ForgeKeys.thisCopy), findsOneWidget);
      expect(
        _in(ArtCategory.printings, find.text('Impressions indisponibles')),
        findsOneWidget,
      );
      expect(
        _in(
          ArtCategory.printings,
          find.text(
            'Vérifiez la connexion. La carte garde son impression actuelle.',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(_in(ArtCategory.printings, find.text('Réessayer')));
      verify(cubit.retryPrintings).called(1);
    });
  });

  group('FT-123 AC-10 — hauteur', () {
    // FT-124 (pivot annoncé) : 404 avec la ligne de filtres, 354 sous 720
    // de haut ; + 42 avec la note.
    test('404, 446 with the language note', () {
      expect(PrintingsPanel.height, 404);
      expect(PrintingsPanel.height + PrintingsPanel.noteHeight, 446);
    });

    for (final (size, height) in const [
      (Size(1280, 720), 404.0),
      (Size(960, 680), 354.0),
      (Size(800, 600), 354.0),
    ]) {
      testWidgets(
        'No overflow at ${size.width.toInt()}×${size.height.toInt()}',
        (tester) async {
          await _pump(tester, _state(_three()), size: size);
          expect(tester.takeException(), isNull);
          final panel = tester.getRect(find.byType(PrintingsPanel));
          expect(panel.height, height);
        },
      );
    }
  });

  group('FT-123 AC-11 — construction à la demande', () {
    testWidgets('400 printings: only the visible tiles are built', (
      tester,
    ) async {
      final many = {
        'OP': [for (var i = 1; i <= 400; i++) _printing('sld', '$i')],
      };
      await _pump(tester, _state(_three(catalog: many)));
      expect(find.byType(PrintingTile).evaluate().length, lessThan(30));
    });
  });
}
