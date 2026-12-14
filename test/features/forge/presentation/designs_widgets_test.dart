import 'package:bloc_test/bloc_test.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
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

const _m11 = CardKey('m11-149');

Design _design(String id, String name, {int day = 1}) => Design(
  id: id,
  name: name,
  identity: 'OB',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, day),
  frontPath: '/designs/$id-front.png',
  size: id == 'a2' ? const ImageSize(2010, 2808) : const ImageSize(1200, 900),
);

final _alter = _design('a1', 'Bolt alter', day: 1);
final _foil = _design('a2', 'Bolt foil-look', day: 2);

PreviewCard _bolt({Design? design, String? missing, int qty = 4}) =>
    PreviewCard(
      key: design == null ? _m11 : CardKey('perso-${design.id}'),
      originalKey: _m11,
      decklistKey: _m11,
      name: 'Lightning Bolt',
      set: 'm11',
      number: '149',
      qty: qty,
      dfc: false,
      thumbnailUrl: design == null
          ? Uri.parse('https://c/normal/m11-149.jpg')
          : Uri.file(design.frontPath),
      identity: 'OB',
      design: design,
      missingDesign: missing,
    );

Printing _printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: 'Christopher Moeller',
  frameEffects: const [],
  releasedAt: DateTime(2010),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

ForgeState _state({
  List<PreviewCard>? cards,
  CardKey? open,
  List<Design> library = const [],
  CropSession? crop,
  DesignNotice? notice,
}) => ForgeState(
  settings: const ForgeSettings(outputDir: '/out'),
  engine: readyEngine,
  cache: sampleCache,
  phase: ForgePhase.preview,
  input: const FileDecklist(name: 'deck-izzet.txt', text: '…'),
  preview: PreviewState(
    summary: const RunSummary(lineCount: 64, cardCount: 100),
    cards: cards ?? [_bolt()],
    open: open,
    catalogs: {
      'OB': [_printing('slc', '83'), _printing('m11', '149')],
    },
    printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
    designs: DesignLibrary(library),
    crop: crop,
    notice: notice,
  ),
);

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _windowSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.pickDesignImage()).thenAnswer((_) async {});
  when(() => cubit.importDesign(any())).thenAnswer((_) async {});
  when(() => cubit.dropDesignOn(any(), any())).thenAnswer((_) async {});
  when(() => cubit.confirmCrop(any())).thenAnswer((_) async => null);
  when(() => cubit.deleteDesign(any())).thenAnswer((_) async {});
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

double _x(WidgetTester tester, Finder f) => tester.getTopLeft(f).dx;

DropDoneDetails _drop(String path) => DropDoneDetails(
  files: [DropItemFile(path)],
  localPosition: Offset.zero,
  globalPosition: Offset.zero,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('fallback'));
    registerFallbackValue(_alter);
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-077 AC-9 — bande des impressions', () {
    // FT-123 (pivot annoncé) : « Designs perso » est une catégorie, sans
    // séparateur ni infobulle du compteur.
    testWidgets('Importer, designs of the card, then Scryfall', (tester) async {
      final cubit = await _pump(
        tester,
        _state(open: _m11, library: [_alter, _foil]),
      );
      expect(find.text('Importer une image'), findsOneWidget);
      expect(find.text('PNG ou JPEG, ou déposez-la ici'), findsOneWidget);
      expect(find.text('Bolt foil-look'), findsOneWidget);
      expect(find.text('2010 × 2808'), findsOneWidget);
      expect(find.text('Bolt alter'), findsOneWidget);
      expect(find.text('Perso'), findsNWidgets(2));
      final import = _x(tester, find.byKey(ForgeKeys.importDesign));
      final foil = _x(tester, find.byKey(ForgeKeys.designTile('a2')));
      final alter = _x(tester, find.byKey(ForgeKeys.designTile('a1')));
      expect(find.byKey(ForgeKeys.designsSeparator), findsNothing);
      final m11 = _x(tester, find.text('M11 149').last);
      expect([import < foil, foil < alter, alter < m11], everyElement(isTrue));
      expect(
        find.byKey(ForgeKeys.category(ArtCategory.designs)),
        findsOneWidget,
      );
      expect(find.byTooltip('Appliquer à tous les exemplaires'), findsNothing);

      await tester.tap(find.byKey(ForgeKeys.designTile('a1')));
      verify(() => cubit.selectDesign(_alter)).called(1);
      await tester.tap(find.byKey(ForgeKeys.importDesign));
      verify(() => cubit.pickDesignImage()).called(1);
    });

    testWidgets('Without any design, only the Import tile is added', (
      tester,
    ) async {
      await _pump(tester, _state(open: _m11));
      expect(find.byKey(ForgeKeys.importDesign), findsOneWidget);
      expect(find.byKey(ForgeKeys.designsSeparator), findsNothing);
      expect(find.text('Perso'), findsNothing);
    });

    testWidgets('A group on a design offers « Revenir à Scryfall »', (
      tester,
    ) async {
      const perso = CardKey('perso-a1');
      final cubit = await _pump(
        tester,
        _state(
          cards: [_bolt(design: _alter)],
          open: perso,
          library: [_alter],
        ),
      );
      expect(find.text('Revenir à Scryfall'), findsOneWidget);
      // FT-123 : aussi dans « Cet exemplaire ».
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.designTile('a1')),
          matching: find.text('Sélectionnée'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.revertToScryfall));
      verify(() => cubit.revertToScryfall()).called(1);
    });

    testWidgets('Dropping an image on the panel imports it; text is ignored', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(open: _m11));
      final target = tester.widget<DropTarget>(
        find.byKey(ForgeKeys.printingsDrop),
      );
      target.onDragDone!(_drop('/u/bolt-alter.png'));
      verify(() => cubit.importDesign('/u/bolt-alter.png')).called(1);
      target.onDragDone!(_drop('/u/deck.txt'));
      verifyNever(() => cubit.importDesign('/u/deck.txt'));
    });
  });

  group('FT-077 AC-9 — grille', () {
    testWidgets('A card with saved designs shows the indicator', (
      tester,
    ) async {
      // FT-122 : tuile simple (1 exemplaire) ; l'éventail porte le même
      // indicateur (copies_view_test).
      await _pump(
        tester,
        _state(cards: [_bolt(qty: 1)], library: [_alter, _foil]),
      );
      final indicator = find.byKey(ForgeKeys.designCount(_m11));
      expect(indicator, findsOneWidget);
      expect(
        find.descendant(of: indicator, matching: find.text('2')),
        findsOneWidget,
      );
      expect(
        find.byTooltip(
          '2 designs perso pour cette carte — ouvrez-la pour les voir',
        ),
        findsOneWidget,
      );
    });

    testWidgets('A tile on a design reads « Perso · Bolt alter »', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          cards: [_bolt(design: _alter, qty: 1)],
          library: [_alter, _foil],
        ),
      );
      expect(find.text('Perso'), findsOneWidget);
      expect(find.text('Bolt alter'), findsOneWidget);
      expect(find.text('M11 149'), findsNothing);
      expect(
        find.byKey(ForgeKeys.designCount(const CardKey('perso-a1'))),
        findsNothing,
      );
    });

    testWidgets('A missing image is flagged on the tile and in the footer', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(cards: [_bolt(missing: 'Bolt alter', qty: 1)]),
      );
      // FT-099 (M5) : puce sur la tuile, barre au-dessus du pied, compte
      // dans le pied (desktop).
      expect(find.text('Image manquante'), findsOneWidget);
      expect(find.text('Déposez-la ici ou ouvrez la carte'), findsNothing);
      expect(
        find.text("« Bolt alter » n'est plus dans Mes designs."),
        findsOneWidget,
      );
      expect(find.text('Garder M11 149'), findsOneWidget);
      expect(find.textContaining('1 image manquante'), findsOneWidget);
      expect(find.textContaining('Forger utilisera'), findsNothing);
    });

    testWidgets('Dropping an image on a tile targets that card', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(cards: [_bolt(qty: 1)]));
      tester
          .widget<DropTarget>(find.byKey(ForgeKeys.cardDrop(_m11)))
          .onDragDone!(_drop('/u/bolt-alter.png'));
      verify(() => cubit.dropDesignOn(_m11, '/u/bolt-alter.png')).called(1);
    });

    testWidgets('A refused file shows its message', (tester) async {
      await _pump(tester, _state(notice: DesignNotice.unreadable));
      expect(
        find.text('Image illisible : choisissez un fichier PNG ou JPEG.'),
        findsOneWidget,
      );
    });
  });

  group('FT-077 AC-9 — cadrage', () {
    CropSession session({
      bool dfc = false,
      ImageSize size = const ImageSize(1200, 900),
    }) => CropSession(
      sourcePath: '/u/bolt-alter.png',
      frame: CropFrame.initial(size),
      cardName: 'Lightning Bolt',
      code: 'M11 149',
      suggestedName: 'bolt-alter',
      applyTo: 4,
      dfc: dfc,
    );

    testWidgets('The crop dialog shows the frozen copy and confirms', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(open: _m11, crop: session()));
      expect(find.text("Cadrer l'image"), findsOneWidget);
      // FT-099 (M2) : ligne du fichier avec l'orientation, une seule aide.
      expect(
        find.text('bolt-alter.png · 1200 × 900 · paysage'),
        findsOneWidget,
      );
      expect(
        find.text(
          "Faites glisser l'image dans le cadre. Trait plein : la coupe. "
          'Pointillé : la marge de sécurité.',
        ),
        findsOneWidget,
      );
      expect(find.text('Nom dans Mes designs'), findsOneWidget);
      expect(
        find.text(
          'Paysage recadré en 63:88 : 644 × 900 px utiles, environ 260 ppp. '
          "L'upscale ×2 fera le reste.",
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(ForgeKeys.cropName), 'Bolt alter');
      await tester.tap(find.text('Enregistrer et appliquer à 4'));
      verify(() => cubit.confirmCrop('Bolt alter')).called(1);
      await tester.tap(find.byKey(ForgeKeys.cropCancel));
      verify(() => cubit.cancelCrop()).called(1);
    });

    testWidgets('A DFC crop has Recto and Verso tabs', (tester) async {
      await _pump(tester, _state(open: _m11, crop: session(dfc: true)));
      await tester.tap(find.text('Verso'));
      await tester.pump();
      expect(find.text('Choisir un fichier…'), findsOneWidget);
      expect(
        find.textContaining('Sans verso perso, la 2e face reste celle de'),
        findsOneWidget,
      );
    });

    testWidgets('A small image is flagged, never blocked', (tester) async {
      await _pump(
        tester,
        _state(
          open: _m11,
          crop: session(size: const ImageSize(500, 700)),
        ),
      );
      expect(
        find.textContaining('Image petite : 500 × 700 px'),
        findsOneWidget,
      );
      expect(find.text('Enregistrer et appliquer à 4'), findsOneWidget);
    });
  });

  group('FT-077 AC-9 — Mes designs', () {
    testWidgets('The header button opens the library; delete asks first', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(library: [_alter, _foil]));
      expect(find.byKey(ForgeKeys.designsButton), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.designsButton));
      await tester.pumpAndSettle();
      expect(find.text('Images de cartes'), findsOneWidget);
      expect(find.text('Bolt alter'), findsOneWidget);
      expect(find.text('Pas dans ce deck'), findsNWidgets(2));

      // FT-099 (M3) : trois icônes par ligne au lieu du menu.
      expect(find.byKey(ForgeKeys.designRename('a1')), findsOneWidget);
      expect(find.byKey(ForgeKeys.designReplace('a1')), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.designDelete('a1')));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer « Bolt alter » ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();
      verify(() => cubit.deleteDesign(_alter)).called(1);
    });

    testWidgets('An empty library says how to start', (tester) async {
      await _pump(tester, _state());
      await tester.tap(find.byKey(ForgeKeys.designsButton));
      await tester.pumpAndSettle();
      expect(find.text("Aucun design pour l'instant"), findsOneWidget);
    });
  });
}
