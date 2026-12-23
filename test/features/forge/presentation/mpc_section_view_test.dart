import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_filters.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_image.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printings_panel.dart';
import 'package:proxyforge/features/forge/presentation/widgets/zoom_button.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/mpc_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-138 L2 : la section MPC Autofill du panneau desktop (AC-4 à AC-8,
/// AC-15, AC-16, AC-18, AC-19).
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

final _dom = mpcImage('dom1', name: 'Lightning Bolt (Dom)');
final _lune = mpcImage(
  'lune1',
  creator: 'Lune',
  dpi: 800,
  tags: const [MpcImage.customArtTag],
);

ForgeState _state(
  MpcSection? mpc, {
  List<PreviewCard>? cards,
  CopyRef copy = const CopyRef('OB', 1),
  CardKey? open,
}) {
  final shown = cards ?? [_card()];
  return const ForgeState(
    settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
    engine: readyEngine,
    cache: sampleCache,
  ).copyWith(
    phase: ForgePhase.preview,
    input: const FileDecklist(name: 'deck-test.txt', text: '…'),
    collapsed: const {ArtCategory.printings},
    preview: PreviewState(
      summary: const RunSummary(lineCount: 1, cardCount: 4),
      cards: shown,
      open: open ?? shown.last.key,
      openCopy: copy,
      catalogs: {
        'OB': [_bolt('2ed', '162'), _bolt('m11', '149')],
      },
      printings: PrintingsLoad.ready,
      mpc: mpc,
    ),
  );
}

MpcSection _ready(
  List<MpcImage> images, {
  MpcFilters filters = MpcFilters.none,
  int limit = 30,
}) => MpcSection(
  open: true,
  load: MpcLoad.ready,
  results: {'Lightning Bolt': images},
  filters: filters,
  limit: limit,
);

Future<(_MockCubit, ThumbLog)> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(1600, 900),
  AppStrings? strings,
  ThumbLog? thumbs,
  Stream<ForgeState> states = const Stream.empty(),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, states, initialState: state);
  when(cubit.toggleMpc).thenAnswer((_) async {});
  when(cubit.retryMpc).thenAnswer((_) async {});
  final log = thumbs ?? ThumbLog();
  Widget page = BlocProvider<ForgeCubit>.value(
    value: cubit,
    child: ForgePage(thumbnailImage: log.call),
  );
  if (strings != null) {
    page = AppStringsScope(strings: strings, child: page);
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      home: page,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return (cubit, log);
}

const _source = 'Images de la communauté, via MPC Autofill';
const _reminder =
    'Déjà en haute définition : ces images ne sont pas agrandies.';

Finder _inSection(Finder f) => find.descendant(
  of: find.byKey(ForgeKeys.category(ArtCategory.mpc)),
  matching: f,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_dom);
    registerFallbackValue(MpcFilters.none);
    registerFallbackValue(FaceSide.front);
    registerFallbackValue(Uri());
    registerFallbackValue(const CardKey('x'));
  });

  void expectMentions() {
    expect(find.textContaining(_source), findsOneWidget);
    expect(find.textContaining(_reminder), findsOneWidget);
  }

  group('AC-4 — repliée, puis ouverte', () {
    testWidgets('No catalog: no section', (tester) async {
      await _pump(tester, _state(null));
      expect(find.byKey(ForgeKeys.category(ArtCategory.mpc)), findsNothing);
      expect(find.text('MPC Autofill'), findsNothing);
    });

    testWidgets('Folded: title, subtitle, same height', (tester) async {
      final (cubit, _) = await _pump(tester, _state(const MpcSection()));
      expect(find.text('MPC Autofill'), findsOneWidget);
      expect(
        find.text('arts de la communauté, haute définition'),
        findsOneWidget,
      );
      expect(find.textContaining(_source), findsNothing);
      expect(
        tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height,
        PrintingsPanel.height,
      );
      await tester.tap(find.byKey(ForgeKeys.categoryToggle(ArtCategory.mpc)));
      verify(cubit.toggleMpc).called(1);
    });

    testWidgets('Searching: mentions, message, 40 px more', (tester) async {
      await _pump(
        tester,
        _state(const MpcSection(open: true, load: MpcLoad.loading)),
      );
      expectMentions();
      expect(find.text('Recherche dans le catalogue…'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height,
        PrintingsPanel.height + 40,
      );
    });

    testWidgets('Opened past the edge: the strip brings it into view', (
      tester,
    ) async {
      final states = StreamController<ForgeState>();
      addTearDown(states.close);
      ForgeState at(MpcSection mpc) =>
          _state(mpc).copyWith(collapsed: const {});
      await _pump(
        tester,
        at(const MpcSection()),
        size: const Size(1000, 900),
        states: states.stream,
      );
      states.add(at(const MpcSection(open: true, load: MpcLoad.loading)));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final mention = tester.getRect(find.textContaining(_source));
      expect(mention.left, greaterThanOrEqualTo(28));
      expect(mention.right, lessThanOrEqualTo(1000));
    });

    testWidgets('A low window gains the same 40 px', (tester) async {
      await _pump(tester, _state(_ready([_dom])), size: const Size(1280, 680));
      expect(
        tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height,
        PrintingsPanel.compactHeight + 40,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Results: creator, dpi, « Art modifié », free name', (
      tester,
    ) async {
      await _pump(tester, _state(_ready([_dom, _lune])));
      expectMentions();
      expect(find.text('Dom'), findsOneWidget);
      expect(find.text('1\u00a0200 dpi'), findsOneWidget);
      expect(find.text('Art modifié'), findsOneWidget);
      expect(find.text('2 images'), findsOneWidget);
      expect(find.byTooltip('Lightning Bolt (Dom)'), findsOneWidget);
      expect(find.byKey(ForgeKeys.mpcFace), findsNothing);
    });
  });

  group('AC-5 — filtres', () {
    testWidgets('Minimum resolution, creator with counts, box, sort', (
      tester,
    ) async {
      final (cubit, _) = await _pump(tester, _state(_ready([_dom, _lune])));
      Future<void> pick(Key menu, String option) async {
        await tester.tap(find.byKey(menu));
        await tester.pump();
        await tester.tap(find.byKey(ForgeKeys.filterOption(option)));
        await tester.pump();
      }

      await pick(ForgeKeys.mpcResolution, '800');
      verify(() => cubit.setMpcFilters(const MpcFilters(minimumDpi: 800)))
          .called(1);
      await tester.tap(find.byKey(ForgeKeys.mpcCreator));
      await tester.pump();
      expect(find.text('Dom · 1'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.filterOption('Lune')));
      await tester.pump();
      verify(() => cubit.setMpcFilters(const MpcFilters(creator: 'Lune')))
          .called(1);
      await tester.tap(find.byKey(ForgeKeys.mpcNoAltered));
      verify(
        () => cubit.setMpcFilters(const MpcFilters(withoutCustomArt: true)),
      ).called(1);
      expect(find.text('Tri : définition'), findsOneWidget);
      await pick(ForgeKeys.mpcSort, 'creator');
      verify(() => cubit.setMpcFilters(const MpcFilters(sort: MpcSort.creator)))
          .called(1);
    });

    testWidgets('No tagged image: no « Sans art modifié »', (tester) async {
      await _pump(tester, _state(_ready([_dom, mpcImage('dom2')])));
      expect(find.byKey(ForgeKeys.mpcNoAltered), findsNothing);
    });

    testWidgets('Active filters are named, counted and cleared', (
      tester,
    ) async {
      const filters = MpcFilters(
        minimumDpi: 1200,
        creator: 'Dom',
        sort: MpcSort.resolution,
      );
      final (cubit, _) = await _pump(
        tester,
        _state(_ready([_dom, _lune], filters: filters)),
      );
      expect(find.text('Définition : 1\u00a0200 dpi et plus'), findsOneWidget);
      expect(find.text('Tri : définition'), findsOneWidget);
      expect(find.text('1 image sur 2'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.mpcCreatorClear));
      verify(
        () => cubit.setMpcFilters(
          const MpcFilters(minimumDpi: 1200, sort: MpcSort.resolution),
        ),
      ).called(1);
      await tester.tap(find.byKey(ForgeKeys.mpcClearAll));
      verify(
        () => cubit.setMpcFilters(const MpcFilters(sort: MpcSort.resolution)),
      ).called(1);
    });
  });

  group('AC-6 — trente, puis la suite', () {
    final many = [for (var i = 0; i < 1426; i++) mpcImage('i$i')];

    testWidgets('« Afficher plus » closes the thirty; mentions stay', (
      tester,
    ) async {
      final (cubit, log) = await _pump(tester, _state(_ready(many)));
      final asked = log.urls.where((u) => u.host == 'drive.google.com').toSet();
      expect(asked.length, lessThan(15), reason: 'visibles seulement');
      expect(find.text('1\u00a0426 images'), findsOneWidget);

      await tester.dragUntilVisible(
        find.byKey(ForgeKeys.mpcMore),
        find.byKey(ForgeKeys.mpcStrip),
        const Offset(-600, 0),
      );
      await tester.pump();
      expect(find.text('30 sur 1\u00a0426'), findsOneWidget);
      // L'en-tête et les filtres suivent le défilement.
      final mention = tester.getRect(find.textContaining(_source));
      expect(mention.left, greaterThanOrEqualTo(28));
      expect(mention.left, lessThan(500));
      await tester.tap(find.byKey(ForgeKeys.mpcResolution));
      await tester.pump();
      expect(find.byKey(ForgeKeys.filterList), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.mpcResolution));
      await tester.pump();

      await tester.tap(find.byKey(ForgeKeys.mpcMore));
      verify(cubit.showMoreMpc).called(1);
    });

    testWidgets('Thirty or fewer: no tile', (tester) async {
      await _pump(tester, _state(_ready([_dom])));
      expect(find.byKey(ForgeKeys.mpcMore), findsNothing);
    });
  });

  group('AC-7 — vides', () {
    testWidgets('Nothing for this card', (tester) async {
      await _pump(tester, _state(_ready(const [])));
      expectMentions();
      expect(find.text('Aucune image pour cette carte'), findsOneWidget);
      expect(
        find.text(
          'Le catalogue de la communauté n’a rien pour Lightning Bolt.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.mpcRetry), findsNothing);
      expect(find.byKey(ForgeKeys.mpcResolution), findsNothing);
    });

    testWidgets('Nothing with these filters', (tester) async {
      const filters = MpcFilters(minimumDpi: 1200, creator: 'Lune');
      final (cubit, _) = await _pump(
        tester,
        _state(_ready([_dom, _lune], filters: filters)),
      );
      expect(find.text('Aucune image ne correspond'), findsOneWidget);
      expect(
        find.text('Aucune image de Lightning Bolt ne réunit ces filtres.'),
        findsOneWidget,
      );
      expect(find.text('0 image sur 2'), findsOneWidget);
      await tester.tap(find.text('Retirer les filtres'));
      verify(() => cubit.setMpcFilters(MpcFilters.none)).called(1);
    });
  });

  group('AC-8 — pannes et refus', () {
    testWidgets('A failure: message and « Réessayer »', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(const MpcSection(open: true, load: MpcLoad.failed)),
      );
      expectMentions();
      expect(find.text('Catalogue indisponible'), findsOneWidget);
      expect(
        find.text(
          'MPC Autofill ne répond pas pour l’instant. Les impressions et vos '
          'designs restent disponibles ; la carte garde son art.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.mpcRetry));
      verify(cubit.retryMpc).called(1);
    });

    testWidgets('A refusal: another message, no button', (tester) async {
      await _pump(
        tester,
        _state(const MpcSection(open: true, load: MpcLoad.refused)),
      );
      expect(find.text('Catalogue indisponible'), findsOneWidget);
      expect(
        find.textContaining('L’app n’en enverra plus avant sa prochaine'),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.mpcRetry), findsNothing);
    });

    testWidgets('A failed thumbnail cannot be applied, only retried', (
      tester,
    ) async {
      final (cubit, _) = await _pump(
        tester,
        _state(_ready([_dom])),
        thumbs: ThumbLog(fail: true),
      );
      await tester.pump();
      expect(_inSection(find.text('Image non téléchargée')), findsOneWidget);
      await tester.tap(find.text('Dom'));
      verifyNever(() => cubit.applyMpc(any()));
      await tester.tap(_inSection(find.text('Réessayer')));
      verify(() => cubit.retryMpcThumbnail(_dom.art.thumbnailUrl)).called(1);
    });

    testWidgets('Google refuses: no « Réessayer »', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(_ready([_dom])),
        thumbs: ThumbLog(fail: true),
      );
      cubit.mpcThumbnailsRefused = true;
      await tester.pump();
      await tester.tap(_inSection(find.text('Réessayer')));
      await tester.pump();
      await tester.pump();
      expect(_inSection(find.text('Image non téléchargée')), findsOneWidget);
      expect(_inSection(find.text('Réessayer')), findsNothing);
    });
  });

  group('AC-16 — appliquer', () {
    testWidgets('Tap applies; hover offers « Aux 4 »', (tester) async {
      final (cubit, _) = await _pump(tester, _state(_ready([_dom, _lune])));
      final tile = find.byKey(ForgeKeys.mpcTile('dom1'));
      await tester.tap(tile);
      verify(() => cubit.applyMpc(_dom)).called(1);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(tile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // L'infobulle ne couvre pas « Aux 4 » : elle est sous l'image.
      expect(find.text('Lightning Bolt (Dom)'), findsNothing);
      await mouse.moveTo(tester.getCenter(find.text('Dom')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Lightning Bolt (Dom)'), findsOneWidget);
      await mouse.moveTo(tester.getCenter(tile));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Aux 4'));
      verify(() => cubit.applyMpcToAll(_dom)).called(1);
      await mouse.removePointer();
    });

    testWidgets('Selected tile, « Cet exemplaire », fan legend, revert', (
      tester,
    ) async {
      final plain = _card(qty: 3);
      final dressed = _card(qty: 1).withMpc(front: _dom.art, back: null);
      final (cubit, _) = await _pump(
        tester,
        _state(_ready([_dom, _lune]), cards: [plain, dressed]),
      );
      final own = find.byKey(ForgeKeys.thisCopy);
      expect(
        find.descendant(of: own, matching: find.text('MPC · Dom')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: own, matching: find.text('MPC Autofill')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.mpcTile('dom1')),
          matching: find.text('Sélectionnée'),
        ),
        findsOneWidget,
      );
      expect(find.text('3 × 2ED 162 · 1 × MPC · Dom'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.revertToScryfall));
      verify(cubit.revertToScryfall).called(1);
    });

    testWidgets('AC-15 — two faces: the selector', (tester) async {
      final (cubit, _) = await _pump(
        tester,
        _state(_ready([_dom]), cards: [_card(dfc: true)]),
      );
      final selector = find.byKey(ForgeKeys.mpcFace);
      expect(selector, findsOneWidget);
      await tester.tap(
        find.descendant(of: selector, matching: find.text('Verso')),
      );
      verify(() => cubit.setMpcFace(FaceSide.back)).called(1);
    });
  });

  group('AC-26 — loupe', () {
    Future<TestGesture> hover(WidgetTester tester, Finder target) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      return mouse;
    }

    ForgeState zoomed(List<MpcImage> images, MpcImage image) {
      final base = _state(_ready(images));
      return base.copyWith(
        preview: base.preview!.copyWith(
          zoom: ZoomSession(
            mode: ZoomMode.mpc,
            card: base.preview!.open!,
            image: image.id,
          ),
        ),
      );
    }

    testWidgets('On hover, next to « Aux 4 »; it does not apply', (
      tester,
    ) async {
      final (cubit, _) = await _pump(tester, _state(_ready([_dom, _lune])));
      expect(find.byKey(ForgeKeys.mpcZoom('dom1')), findsNothing);
      await hover(tester, find.byKey(ForgeKeys.mpcTile('dom1')));
      expect(find.text('Aux 4'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.mpcZoom('dom1')));
      verify(() => cubit.openZoomMpc(_dom)).called(1);
      verifyNever(() => cubit.applyMpc(any()));
    });

    testWidgets('A missing image has nothing to enlarge', (tester) async {
      await _pump(tester, _state(_ready([_dom])), thumbs: ThumbLog(fail: true));
      await tester.pump();
      await hover(tester, find.byKey(ForgeKeys.mpcTile('dom1')));
      expect(find.byKey(ForgeKeys.mpcZoom('dom1')), findsNothing);
    });

    testWidgets('The view: creator, resolution, 800 px, one at a time', (
      tester,
    ) async {
      final (cubit, log) = await _pump(tester, zoomed([_dom, _lune], _lune));
      final column = find.byKey(ForgeKeys.zoomColumn);
      for (final text in [
        'Lightning Bolt',
        'MPC · Lune',
        'Art modifié',
        'Image : MPC Autofill · 800 dpi',
        'image 2 / 2',
        "changer d'image",
      ]) {
        expect(
          find.descendant(of: column, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(log.urls, contains(_lune.art.largeUrl));
      expect(log.urls, isNot(contains(_lune.art.imageUrl)));
      // La voisine n'est pas demandée d'avance.
      expect(log.urls, isNot(contains(_dom.art.largeUrl)));
      expect(find.text('Retour aux images'), findsOneWidget);
      await tester.tap(find.text('Utiliser cette image'));
      verify(cubit.useZoomedPrinting).called(1);
    });

    testWidgets('The image already worn: « Sélectionnée »', (tester) async {
      final dressed = _card(qty: 1).withMpc(front: _dom.art, back: null);
      final base = _state(_ready([_dom, _lune]), cards: [dressed]);
      await _pump(
        tester,
        base.copyWith(
          preview: base.preview!.copyWith(
            zoom: ZoomSession(
              mode: ZoomMode.mpc,
              card: dressed.key,
              image: 'dom1',
            ),
          ),
        ),
      );
      expect(find.byKey(ForgeKeys.zoomUse), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.zoomColumn),
          matching: find.text('Sélectionnée'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('« Cet exemplaire » enlarges its MPC image, not the printing', (
      tester,
    ) async {
      final dressed = _card(qty: 1).withMpc(front: _dom.art, back: null);
      final (cubit, _) = await _pump(
        tester,
        _state(const MpcSection(), cards: [_card(qty: 3), dressed]),
      );
      final own = find.byKey(ForgeKeys.thisCopy);
      await hover(
        tester,
        find.descendant(of: own, matching: find.text('MPC · Dom')),
      );
      await tester.tap(
        find.descendant(of: own, matching: find.byType(ZoomButton)),
      );
      verify(() => cubit.openZoom(dressed.key)).called(1);
      verifyNever(() => cubit.openZoomPrinting(any()));
    });

    testWidgets('In English', (tester) async {
      final base = zoomed([_dom, _lune], _dom);
      await _pump(tester, base, strings: const AppStringsEn());
      for (final text in [
        'Image: MPC Autofill · 1,200 dpi',
        'image 1 / 2',
        'Use this image',
        'Back to images',
        'change image',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });
  });

  testWidgets('AC-18 — the large view names the source, shows 800 px', (
    tester,
  ) async {
    final dressed = _card(qty: 1).withMpc(front: _dom.art, back: null);
    final base = _state(null, cards: [dressed]);
    final (_, log) = await _pump(
      tester,
      base.copyWith(
        preview: base.preview!.copyWith(
          open: null,
          openCopy: null,
          zoom: ZoomSession(mode: ZoomMode.cards, card: dressed.key),
        ),
      ),
    );
    final column = find.byKey(ForgeKeys.zoomColumn);
    expect(
      find.descendant(of: column, matching: find.text('MPC · Dom')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: column, matching: find.text('Image : MPC Autofill')),
      findsOneWidget,
    );
    expect(log.urls, contains(_dom.art.largeUrl));
    expect(log.urls, isNot(contains(_dom.art.imageUrl)));
  });

  testWidgets('AC-19 — English copy', (tester) async {
    await _pump(
      tester,
      _state(_ready([_dom, _lune])),
      strings: const AppStringsEn(),
    );
    expect(
      find.textContaining('Community images, via MPC Autofill'),
      findsOneWidget,
    );
    expect(find.text('Minimum resolution'), findsOneWidget);
    expect(find.text('No altered art'), findsOneWidget);
    expect(find.text('Sort: resolution'), findsOneWidget);
    expect(find.text('1,200 dpi'), findsOneWidget);
    expect(find.text('2 images'), findsOneWidget);
  });

  group('Relecture de L2', () {
    // Les débordements n'ont de sens qu'avec les vraies polices.
    setUpAll(loadBundledFonts);

    for (final size in const [Size(1600, 900), Size(1280, 680)]) {
      testWidgets('A French MPC copy: no language chip, no overflow $size', (
        tester,
      ) async {
        final dressed = _card(qty: 1)
            .withExplicitLang(CardLanguage.fr)
            .withMpc(front: _dom.art, back: null);
        await _pump(
          tester,
          _state(const MpcSection(), cards: [_card(qty: 3), dressed]),
          size: size,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byKey(ForgeKeys.thisCopy),
            matching: find.text(CardLanguage.fr.tag),
          ),
          findsNothing,
        );
      });
    }

    testWidgets('Half a card in MPC keeps its language chip', (tester) async {
      final half = _card(
        qty: 1,
        dfc: true,
      ).withExplicitLang(CardLanguage.fr).withMpc(front: _dom.art, back: null);
      await _pump(tester, _state(const MpcSection(), cards: [half]));
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.thisCopy),
          matching: find.text(CardLanguage.fr.tag),
        ),
        findsOneWidget,
      );
    });

    testWidgets('« Sans art modifié » says what it can tell', (tester) async {
      await _pump(tester, _state(_ready([_dom, _lune])));
      expect(
        find.byTooltip(
          'Écarte les images étiquetées « Custom Art ». Beaucoup d’images '
          'n’ont pas d’étiquette.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Nothing for the back: the back is named', (tester) async {
      await _pump(
        tester,
        _state(
          MpcSection(
            open: true,
            load: MpcLoad.ready,
            face: FaceSide.back,
            results: {
              'Lightning Bolt': [_dom],
              'Dos': const [],
            },
          ),
          cards: [_card(dfc: true)],
        ),
      );
      expect(
        find.text('Le catalogue de la communauté n’a rien pour Dos.'),
        findsOneWidget,
      );
    });

    testWidgets('A new sort starts from its first image', (tester) async {
      final states = StreamController<ForgeState>();
      addTearDown(states.close);
      final images = [
        for (var i = 0; i < 30; i++)
          mpcImage('i$i', creator: 'C$i', dpi: 300 + i),
      ];
      await _pump(
        tester,
        _state(
          _ready(images, filters: const MpcFilters(sort: MpcSort.catalog)),
        ),
        size: const Size(1280, 720),
        states: states.stream,
      );
      for (var i = 0; i < 12; i++) {
        await tester.drag(
          find.byKey(ForgeKeys.mpcStrip),
          const Offset(-600, 0),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.byKey(ForgeKeys.mpcTile('i29')), findsOneWidget);
      states.add(
        _state(
          _ready(images, filters: const MpcFilters(sort: MpcSort.resolution)),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final best = tester.getRect(find.byKey(ForgeKeys.mpcTile('i29')));
      expect(best.left, greaterThanOrEqualTo(0));
      expect(best.right, lessThan(1280));
      expectMentions();
    });

    testWidgets('A screen reader hears the source and the reminder', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _state(_ready([_dom])));
      final node = tester.getSemantics(
        find.byKey(ForgeKeys.categoryToggle(ArtCategory.mpc)),
      );
      expect('${node.label} ${node.value}', contains(_source));
      expect('${node.label} ${node.value}', contains(_reminder));
      handle.dispose();
    });
  });

  group('AC-19 — the other states in English', () {
    for (final (name, section, texts) in [
      (
        'empty',
        _ready(const []),
        [
          'No image for this card',
          'The community catalog has nothing for Lightning Bolt.',
        ],
      ),
      (
        'filtered',
        _ready([_dom], filters: const MpcFilters(minimumDpi: 1400)),
        ['No matching image', 'Clear filters'],
      ),
      (
        'failed',
        const MpcSection(open: true, load: MpcLoad.failed),
        ['Catalog unavailable', 'Try again'],
      ),
      (
        'refused',
        const MpcSection(open: true, load: MpcLoad.refused),
        ['Catalog unavailable'],
      ),
      (
        'loading',
        const MpcSection(open: true, load: MpcLoad.loading),
        ['Searching the catalog…', 'searching…'],
      ),
      ('folded', const MpcSection(), ['community art, high resolution']),
    ]) {
      testWidgets(name, (tester) async {
        await _pump(tester, _state(section), strings: const AppStringsEn());
        for (final text in texts) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      });
    }

    testWidgets('missing image, tooltip', (tester) async {
      await _pump(
        tester,
        _state(_ready([_lune])),
        strings: const AppStringsEn(),
        thumbs: ThumbLog(fail: true),
      );
      await tester.pump();
      expect(_inSection(find.text('Image not downloaded')), findsOneWidget);
      expect(
        find.byTooltip(
          'Leaves out images tagged “Custom Art”. Many images have no tag.',
        ),
        findsOneWidget,
      );
    });
  });
}
