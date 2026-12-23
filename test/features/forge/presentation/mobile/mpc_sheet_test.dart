import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_filters.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_image.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/mpc_fakes.dart';
import '../../../../support/web_home_support.dart';

/// FT-138 L3 : la section MPC Autofill de la feuille du téléphone (AC-20,
/// MP13 à MP15 ; AC-26 pour la loupe).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};

  @override
  bool mpcThumbnailsRefused = false;
}

Printing _bolt(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: 'Christopher Rush',
  frameEffects: const [],
  releasedAt: DateTime(1993),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

PreviewCard _card({int qty = 4, bool dfc = false}) => PreviewCard(
  key: const CardKey('2ed-162'),
  originalKey: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  set: '2ed',
  number: '162',
  qty: qty,
  dfc: dfc,
  thumbnailUrl: Uri.parse('https://c/normal/2ed-162.jpg'),
  backThumbnailUrl: dfc ? Uri.parse('https://c/normal/2ed-162-b.jpg') : null,
  identity: 'OB',
  details: CardDetails(
    faceNames: dfc ? const ['Lightning Bolt', 'Dos'] : const [],
  ),
);

/// Quinze créateurs : la liste a son champ de recherche.
List<MpcImage> _many(int n) => [
  for (var i = 0; i < n; i++)
    mpcImage(
      'm$i',
      creator: 'C${i % 15}',
      tags: i == 1 ? const [MpcImage.customArtTag] : const [],
    ),
];

MpcSection _ready(
  List<MpcImage> images, {
  MpcFilters filters = MpcFilters.none,
  int limit = 30,
  FaceSide face = FaceSide.front,
}) => MpcSection(
  open: true,
  load: MpcLoad.ready,
  results: {'Lightning Bolt': images},
  filters: filters,
  limit: limit,
  face: face,
);

ForgeState _state(
  MpcSection? mpc, {
  List<PreviewCard>? cards,
  bool printings = true,
  ZoomSession? zoom,
}) {
  final shown = cards ?? [_card()];
  return const ForgeState(
    settings: ForgeSettings(outputDir: '/out'),
    engine: readyEngine,
    cache: sampleCache,
  ).copyWith(
    phase: ForgePhase.preview,
    input: const FileDecklist(name: 'deck-test.txt', text: '…'),
    collapsed: const {ArtCategory.printings},
    preview: PreviewState(
      summary: const RunSummary(lineCount: 1, cardCount: 4),
      cards: shown,
      open: shown.last.key,
      openCopy: const CopyRef('OB', 1),
      catalogs: {
        'OB': [
          if (printings) ...[_bolt('2ed', '162'), _bolt('m11', '149')],
        ],
      },
      printings: PrintingsLoad.ready,
      mpc: mpc,
      zoom: zoom,
    ),
  );
}

Future<(_MockCubit, ThumbLog)> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(390, 844),
  bool fail = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  final log = ThumbLog(fail: fail);
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(cubit.toggleMpc).thenAnswer((_) async {});
  when(cubit.retryMpc).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: log.call,
          isWeb: false,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return (cubit, log);
}

final _head = find.byKey(MobileKeys.sheetCategory(ArtCategory.mpc));

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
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
    registerFallbackValue(mpcImage('x'));
    registerFallbackValue(MpcFilters.none);
    registerFallbackValue(FaceSide.front);
  });

  group('MP13 — repliée', () {
    testWidgets('A line under the printings, nothing asked', (tester) async {
      final (cubit, log) = await _pump(tester, _state(const MpcSection()));
      expect(
        find.descendant(of: _head, matching: find.text('MPC Autofill')),
        findsOneWidget,
      );
      expect(
        find.text('arts de la communauté, haute définition'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(_head).dy,
        greaterThan(
          tester
              .getTopLeft(
                find.byKey(MobileKeys.sheetCategory(ArtCategory.printings)),
              )
              .dy,
        ),
      );
      expect(find.textContaining('via MPC Autofill'), findsNothing);
      expect(log.urls.where((u) => u.host.contains('google')), isEmpty);
      verifyNever(cubit.toggleMpc);
      await tester.tap(_head);
      verify(cubit.toggleMpc).called(1);
    });

    testWidgets('No catalog: no trace', (tester) async {
      await _pump(tester, _state(null));
      expect(_head, findsNothing);
      expect(find.textContaining('MPC'), findsNothing);
    });

    testWidgets('A card without printings still has it', (tester) async {
      await _pump(tester, _state(const MpcSection(), printings: false));
      expect(_head, findsOneWidget);
    });
  });

  group('MP14 — ouverte', () {
    testWidgets('Source and reminder, filters that scroll, the count on its '
        'line, three columns', (tester) async {
      final (cubit, _) = await _pump(tester, _state(_ready(_many(40))));
      final source = find.text(
        'Images de la communauté, via MPC Autofill. Déjà en haute '
        'définition : ces images ne sont pas agrandies.',
      );
      expect(source, findsOneWidget);
      final resolution = find.byKey(ForgeKeys.mpcResolution);
      final count = find.text('40 images');
      await _scrollTo(tester, resolution);
      expect(
        tester.getTopLeft(source).dy,
        lessThan(tester.getTopLeft(resolution).dy),
      );
      expect(
        tester.getTopLeft(count).dy,
        greaterThan(tester.getBottomLeft(resolution).dy),
      );
      // Le tri est hors de l'écran tant que la ligne n'a pas défilé.
      final sort = find.byKey(ForgeKeys.mpcSort);
      expect(tester.getTopLeft(sort).dx, greaterThan(390));
      await tester.drag(resolution, const Offset(-900, 0));
      await tester.pump();
      expect(tester.getTopRight(sort).dx, lessThanOrEqualTo(390));

      final tile = find.byKey(ForgeKeys.mpcTile('m0'));
      await _scrollTo(tester, tile);
      final tops = [
        for (final id in ['m0', 'm1', 'm2', 'm3'])
          tester.getTopLeft(find.byKey(ForgeKeys.mpcTile(id))),
      ];
      expect(tops[1].dy, tops[0].dy);
      expect(tops[2].dy, tops[0].dy);
      expect(tops[3].dy, greaterThan(tops[0].dy));
      expect(tops[3].dx, tops[0].dx);
      expect(tester.getSize(tile).width, closeTo(111.3, .5));
      expect(
        tester.getTopRight(find.byKey(ForgeKeys.mpcTile('m2'))).dx,
        closeTo(374, .01),
      );

      await tester.tap(tile);
      verify(() => cubit.applyMpc(any(that: isA<MpcImage>()))).called(1);
    });

    testWidgets('« Afficher plus » closes the grid', (tester) async {
      final (cubit, _) = await _pump(tester, _state(_ready(_many(40))));
      final more = find.byKey(ForgeKeys.mpcMore);
      expect(more, findsNothing);
      await _scrollTo(tester, more);
      expect(find.text('30 sur 40'), findsOneWidget);
      await tester.tap(more);
      verify(cubit.showMoreMpc).called(1);
    });

    testWidgets('The rows are built on demand', (tester) async {
      final (_, log) = await _pump(tester, _state(_ready(_many(30))));
      final asked = log.urls.where((u) => u.toString().contains('m29'));
      expect(asked, isEmpty);
    });

    for (final size in const [Size(390, 844), Size(360, 640), Size(320, 568)])
      testWidgets(
        'A list stays inside the screen, ${size.width.round()} wide',
        (tester) async {
          final (cubit, _) = await _pump(
            tester,
            _state(_ready(_many(40))),
            size: size,
          );
          final creator = find.byKey(ForgeKeys.mpcCreator);
          await _scrollTo(tester, creator);
          await tester.tap(creator);
          await tester.pump();
          final list = tester.getRect(find.byKey(ForgeKeys.filterList));
          expect(list.left, greaterThanOrEqualTo(0));
          expect(list.right, lessThanOrEqualTo(size.width));
          expect(list.top, greaterThanOrEqualTo(0));
          expect(list.bottom, lessThanOrEqualTo(size.height));
          // Assez haute pour s'en servir.
          expect(list.height, greaterThan(150));
          await tester.tap(find.byKey(ForgeKeys.filterOption('C0')));
          verify(() => cubit.setMpcFilters(MpcFilters.none.withCreator('C0')))
              .called(1);
        },
      );

    testWidgets('The keyboard lifts the sheet: the list stays under the status '
        'bar and above the keys', (tester) async {
      await _pump(
        tester,
        _state(_ready(_many(40))),
        size: const Size(375, 667),
      );
      tester.view.padding = const FakeViewPadding(top: 20);
      addTearDown(tester.view.reset);
      await tester.pump();
      final creator = find.byKey(ForgeKeys.mpcCreator);
      await _scrollTo(tester, creator);
      await tester.tap(creator);
      await tester.pump();
      for (final keys in const [150.0, 300.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: keys);
        await tester.pump();
      }
      await tester.pump();
      final list = tester.getRect(find.byKey(ForgeKeys.filterList));
      expect(list.top, greaterThanOrEqualTo(20));
      expect(list.bottom, lessThanOrEqualTo(667 - 300));
      expect(list.height, greaterThan(150));
    });

    testWidgets('Two faces: Recto · Verso', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(_ready(_many(3)), cards: [_card(dfc: true)]),
      );
      final back = find.descendant(
        of: find.byKey(ForgeKeys.mpcFace),
        matching: find.text('Verso'),
      );
      await _scrollTo(tester, back);
      await tester.tap(back);
      verify(() => cubit.setMpcFace(FaceSide.back)).called(1);
    });

    testWidgets('« Cet exemplaire » wears it, and can go back', (tester) async {
      final image = mpcImage('m0');
      final (cubit, _) = await _pump(
        tester,
        _state(
          _ready([image]),
          cards: [_card().withMpc(front: image.art, back: null)],
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.sheetThisCopy),
          matching: find.text('MPC · Dom'),
        ),
        findsOneWidget,
      );
      // Le créateur se lit en entier sous la vignette de 64.
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.descendant(
                of: find.byKey(MobileKeys.sheetThisCopy),
                matching: find.text('MPC · Dom'),
              ),
            )
            .didExceedMaxLines,
        isFalse,
      );
      final revert = find.byKey(MobileKeys.revertToScryfall);
      expect(revert, findsOneWidget);
      await tester.tap(revert);
      verify(cubit.revertToScryfall).called(1);
      await _scrollTo(tester, find.byKey(ForgeKeys.mpcTile('m0')));
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.mpcTile('m0')),
          matching: find.text('Sélectionnée'),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('Opened at the bottom of the sheet, it comes into view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = _MockCubit();
    final states = StreamController<ForgeState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: _state(const MpcSection()));
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: MobileForgePage(
            thumbnailImage: ThumbLog().call,
            isWeb: false,
            onHome: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await _scrollTo(tester, _head);
    states.add(_state(const MpcSection(open: true, load: MpcLoad.loading)));
    // Le squelette bouge sans fin : pas de pumpAndSettle.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final body = tester.getRect(find.byKey(MobileKeys.sheetBody));
    final searching = tester.getRect(find.text('Recherche dans le catalogue…'));
    expect(searching.bottom, lessThanOrEqualTo(body.bottom));
    expect(tester.getRect(_head).top, greaterThanOrEqualTo(body.top - 14));
  });

  group('MP2, MP8 à MP11, MP15 — les autres états', () {
    testWidgets('Searching', (tester) async {
      await _pump(
        tester,
        _state(const MpcSection(open: true, load: MpcLoad.loading)),
      );
      expect(find.text('Recherche dans le catalogue…'), findsOneWidget);
      expect(find.byKey(ForgeKeys.mpcResolution), findsNothing);
      expect(find.textContaining('via MPC Autofill'), findsOneWidget);
    });

    testWidgets('A failure can be retried', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(const MpcSection(open: true, load: MpcLoad.failed)),
      );
      expect(find.text('Catalogue indisponible'), findsOneWidget);
      expect(find.textContaining('via MPC Autofill'), findsOneWidget);
      final retry = find.byKey(ForgeKeys.mpcRetry);
      await _scrollTo(tester, retry);
      await tester.tap(retry);
      verify(cubit.retryMpc).called(1);
    });

    testWidgets('A refusal cannot', (tester) async {
      await _pump(
        tester,
        _state(const MpcSection(open: true, load: MpcLoad.refused)),
      );
      expect(find.text('Catalogue indisponible'), findsOneWidget);
      expect(find.byKey(ForgeKeys.mpcRetry), findsNothing);
    });

    testWidgets('Nothing, or nothing with these filters', (tester) async {
      await _pump(tester, _state(_ready(const [])));
      expect(find.text('Aucune image pour cette carte'), findsOneWidget);
      expect(find.byKey(ForgeKeys.mpcResolution), findsNothing);

      final (cubit, _) = await _pump(
        tester,
        _state(
          _ready([
            mpcImage('a', dpi: 300),
          ], filters: MpcFilters.none.withMinimumDpi(1200)),
        ),
      );
      expect(find.text('Aucune image ne correspond'), findsOneWidget);
      final clear = find.text('Retirer les filtres');
      await _scrollTo(tester, clear);
      await tester.tap(clear);
      verify(() => cubit.setMpcFilters(MpcFilters.none)).called(1);
    });

    testWidgets('A missing thumbnail does not apply', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(_ready(_many(3))),
        fail: true,
      );
      final tile = find.byKey(ForgeKeys.mpcTile('m0'));
      await _scrollTo(tester, tile);
      await tester.pump();
      expect(
        find.descendant(of: tile, matching: find.text('Image non téléchargée')),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.mpcZoom('m0')), findsNothing);
      await tester.tap(tile, warnIfMissed: false);
      verifyNever(() => cubit.applyMpc(any()));
    });
  });

  group('AC-26 — la loupe', () {
    testWidgets('Always there, and applies nothing', (tester) async {
      final (cubit, _) = await _pump(tester, _state(_ready(_many(3))));
      final zoom = find.byKey(ForgeKeys.mpcZoom('m0'));
      await _scrollTo(tester, zoom);
      await tester.tap(zoom);
      verify(() => cubit.openZoomMpc(any())).called(1);
      verifyNever(() => cubit.applyMpc(any()));
    });

    testWidgets('A screen reader opens it without applying', (tester) async {
      final handle = tester.ensureSemantics();
      final (cubit, _) = await _pump(tester, _state(_ready(_many(3))));
      final zoom = find.byKey(ForgeKeys.mpcZoom('m0'));
      await _scrollTo(tester, zoom);
      final node = tester.getSemantics(zoom);
      expect(node.label, "Agrandir — n'applique pas l'image");
      node.owner!.performAction(node.id, SemanticsAction.tap);
      verify(() => cubit.openZoomMpc(any())).called(1);
      verifyNever(() => cubit.applyMpc(any()));
      handle.dispose();
    });

    testWidgets('Alone for a screen reader, its arrows work', (tester) async {
      final handle = tester.ensureSemantics();
      final (cubit, _) = await _pump(
        tester,
        _state(
          _ready(_many(3)),
          zoom: const ZoomSession(
            mode: ZoomMode.mpc,
            card: CardKey('2ed-162'),
            image: 'm1',
          ),
        ),
      );
      expect(
        find.semantics.byLabel(RegExp('Afficher|Exemplaires')),
        findsNothing,
      );
      expect(find.semantics.byLabel('Retour aux images'), findsOne);
      final next = tester.getSemantics(find.byKey(ForgeKeys.zoomNext));
      next.owner!.performAction(next.id, SemanticsAction.tap);
      verify(() => cubit.zoomStep(1)).called(1);
      handle.dispose();
    });

    testWidgets('« Annuler » stays behind it', (tester) async {
      final base = _state(
        _ready(_many(3)),
        zoom: const ZoomSession(
          mode: ZoomMode.mpc,
          card: CardKey('2ed-162'),
          image: 'm1',
        ),
      );
      final (cubit, _) = await _pump(
        tester,
        base.copyWith(
          preview: base.preview!.copyWith(
            undo: PreviewUndo(
              kind: PreviewUndoKind.appliedToAll,
              name: 'Lightning Bolt',
              qty: 4,
              code: 'MPC · C0',
              previousText: '…',
              previous: base.preview!,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(MobileKeys.undoButton), findsOneWidget);
      await tester.tap(find.text('Utiliser cette image'));
      verify(cubit.useZoomedPrinting).called(1);
    });

    testWidgets('The whole screen: image, creator, resolution, neighbours', (
      tester,
    ) async {
      final (cubit, log) = await _pump(
        tester,
        _state(
          _ready(_many(3)),
          zoom: const ZoomSession(
            mode: ZoomMode.mpc,
            card: CardKey('2ed-162'),
            image: 'm1',
          ),
        ),
      );
      final view = find.byKey(MobileKeys.mpcZoom);
      expect(tester.getSize(view), const Size(390, 844));
      Finder inView(String text) =>
          find.descendant(of: view, matching: find.text(text));
      expect(inView('MPC · C1'), findsOneWidget);
      expect(inView('Image : MPC Autofill · 1\u{a0}200 dpi'), findsOneWidget);
      expect(inView('Art modifié'), findsOneWidget);
      expect(inView('image 2 / 3'), findsOneWidget);
      expect(log.urls, contains(_many(2).last.art.largeUrl));
      expect(log.urls, isNot(contains(_many(3).last.art.largeUrl)));

      await tester.tap(find.byKey(ForgeKeys.zoomNext));
      verify(() => cubit.zoomStep(1)).called(1);
      await tester.tap(find.byKey(ForgeKeys.zoomPrev));
      verify(() => cubit.zoomStep(-1)).called(1);
      await tester.tap(inView('Utiliser cette image'));
      verify(cubit.useZoomedPrinting).called(1);
      await tester.tap(inView('Retour aux images'));
      verify(cubit.closeZoom).called(1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('The image worn cannot be used again', (tester) async {
      final image = _many(1).single;
      await _pump(
        tester,
        _state(
          _ready([image]),
          cards: [_card().withMpc(front: image.art, back: null)],
          zoom: ZoomSession(
            mode: ZoomMode.mpc,
            card: _card().withMpc(front: image.art, back: null).key,
            image: 'm0',
          ),
        ),
        size: const Size(360, 640),
      );
      final view = find.byKey(MobileKeys.mpcZoom);
      expect(
        find.descendant(of: view, matching: find.text('Utiliser cette image')),
        findsNothing,
      );
      expect(
        find.descendant(of: view, matching: find.text('Sélectionnée')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('The system back closes it, not the app', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(
          _ready(_many(3)),
          zoom: const ZoomSession(
            mode: ZoomMode.mpc,
            card: CardKey('2ed-162'),
            image: 'm0',
          ),
        ),
      );
      await tester.binding.handlePopRoute();
      verify(cubit.closeZoom).called(1);
    });
  });

  for (final size in const [Size(360, 640), Size(320, 568), Size(430, 932)]) {
    testWidgets('Fits ${size.width.round()} wide', (tester) async {
      await _pump(tester, _state(_ready(_many(40))), size: size);
      await _scrollTo(tester, find.byKey(ForgeKeys.mpcTile('m3')));
      expect(tester.takeException(), isNull);
    });
  }
}
