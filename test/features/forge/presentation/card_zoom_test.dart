import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_zoom_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/corrected_image.dart';
import 'package:proxyforge/features/forge/presentation/zoom_shortcuts.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

/// FT-084 AC-3 → AC-7 (desktop) : loupe de la tuile et de la bande, Espace,
/// vue grande carte (infos, faces, états de l'image, mise à l'échelle),
/// raccourcis, sans effet de bord, mode impressions.

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _windowSize = Size(960, 680 + BrandBar.height);

CardFace _face(String key, {FaceSide side = FaceSide.front, String? source}) =>
    CardFace(
      side: side,
      imageUrl: Uri.parse(
        'https://cards.scryfall.io/png/${side.name}/$key.png',
      ),
      source: source,
    );

PreviewCard _card(
  String key,
  String name, {
  String oracle = 'O',
  bool dfc = false,
  bool lowRes = false,
  CardLanguage lang = CardLanguage.en,
  bool thumbnail = true,
  List<CardFace>? large,
  CardDetails details = const CardDetails(),
  int qty = 1,
}) {
  final print = key.split('~').first;
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: print.split('-').first,
    number: print.split('-').last,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: thumbnail ? Uri.parse('https://c/normal/$key.jpg') : null,
    backThumbnailUrl: dfc ? Uri.parse('https://c/normal/b/$key.jpg') : null,
    oracleId: oracle,
    lang: lang,
    lowRes: lowRes,
    large: large ?? [_face(key), if (dfc) _face(key, side: FaceSide.back)],
    details: details,
  );
}

final _kambal = _card(
  'otj-211',
  'Kambal, Profiteering Mayor',
  oracle: 'OK',
  details: const CardDetails(
    faceNames: ['Kambal, Profiteering Mayor'],
    artist: 'Artiste Kambal',
    setName: 'Outlaws of Thunder Junction',
    releaseYear: 2024,
  ),
);
final _baron = _card('otj-195', 'Baron Bertram Graywater', oracle: 'OB');
final _tolvada = _card(
  'mom-241',
  'Invasion of Tolvada // The Broken Sky',
  oracle: 'OT',
  dfc: true,
  qty: 2,
  details: const CardDetails(
    faceNames: ['Invasion of Tolvada', 'The Broken Sky'],
    setName: 'March of the Machine',
    releaseYear: 2023,
  ),
);
final _skyclave = _card(
  'znr-39~fr',
  'Skyclave Apparition',
  oracle: 'OS',
  lowRes: true,
  lang: CardLanguage.fr,
  large: [
    CardFace(
      side: FaceSide.front,
      imageUrl: Uri.parse(
        'https://cards.scryfall.io/large/front/znr-39-fr.jpg',
      ),
    ),
  ],
);
final _blind = _card('tst-1', 'Blind', oracle: 'OX', thumbnail: false);

Printing _print(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Swords to Plowshares',
  printedName: null,
  artist: 'Artiste $set',
  frameEffects: const [],
  releasedAt: DateTime(2023),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

final _swords = _card('who-212', 'Swords to Plowshares', oracle: 'OSW');
final _catalogs = {
  'OSW': [_print('who', '212'), _print('sta', '10'), _print('cmr', '41')],
};

ForgeState _state({
  List<PreviewCard>? cards,
  CardKey? open,
  ZoomSession? zoom,
  Set<CardKey> flipped = const {},
  bool printColors = false,
}) {
  final all = cards ?? [_kambal, _baron, _blind, _tolvada, _skyclave, _swords];
  const settings = ForgeSettings(outputDir: '/out');
  return ForgeState(
    settings: printColors
        ? settings.copyWith(
            print: settings.print.copyWith(colorPreset: ColorPreset.vivid),
          )
        : settings,
    engine: readyEngine,
    cache: sampleCache,
    phase: ForgePhase.preview,
    input: const FileDecklist(name: 'deck.txt', text: '…'),
    preview: PreviewState(
      summary: RunSummary(lineCount: all.length, cardCount: all.length),
      cards: all,
      open: open,
      catalogs: _catalogs,
      printings: PrintingsLoad.ready,
      zoom: zoom,
      flipped: flipped,
      printColors: printColors,
    ),
  );
}

ZoomSession _zoomOn(PreviewCard card, {FaceSide face = FaceSide.front}) =>
    ZoomSession(mode: ZoomMode.cards, card: card.key, face: face);

typedef _Images = ImageProvider Function(Uri url);

Future<MockForgeCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Stream<ForgeState>? stream,
  Size size = _windowSize,
  _Images images = fakeThumbnail,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(
    cubit,
    stream ?? const Stream<ForgeState>.empty(),
    initialState: state,
  );
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  when(() => cubit.changeZoomedPrinting()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: images),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Finder _tile(PreviewCard c) => find.byKey(ValueKey('tile-${c.key.value}'));
Finder _inView(Finder f) =>
    find.descendant(of: find.byKey(ForgeKeys.zoomView), matching: f);

/// Le focus primaire est dans [f].
bool _focusIn(Finder f) {
  final ctx = FocusManager.instance.primaryFocus?.context;
  return ctx != null &&
      find
          .descendant(
            of: f,
            matching: find.byElementPredicate((e) => e == ctx),
            matchRoot: true,
          )
          .evaluate()
          .isNotEmpty;
}

/// Tab jusqu'à la tuile de [c].
Future<void> _tabTo(WidgetTester tester, PreviewCard c) async {
  for (var i = 0; i < 40 && !_focusIn(_tile(c)); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
  expect(_focusIn(_tile(c)), isTrue, reason: 'tuile ${c.name} focalisée');
}

/// Décode pour de bon l'image factice (partagée par toutes les URL).
Future<void> _decodeFake(WidgetTester tester) async {
  await tester.runAsync(
    () => precacheImage(
      fakeThumbnail(Uri()),
      tester.element(find.byType(ForgePage)),
    ),
  );
  await tester.pump();
}

Future<TestGesture> _hover(WidgetTester tester, Finder target) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  await mouse.moveTo(tester.getCenter(target));
  await tester.pump();
  return mouse;
}

/// Image qui ne finit jamais de charger, ou qui échoue.
class _StuckImage extends ImageProvider<_StuckImage> {
  const _StuckImage({this.fail = false});
  final bool fail;

  @override
  Future<_StuckImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_StuckImage key, ImageDecoderCallback d) {
    final done = Completer<ImageInfo>();
    if (fail) done.completeError(StateError('HD indisponible'));
    return OneFrameImageStreamCompleter(done.future);
  }
}

ImageProvider _stuckLarge(Uri url) =>
    url.path.contains('/png/') ? const _StuckImage() : fakeThumbnail(url);
ImageProvider _failingLarge(Uri url) => url.path.contains('/png/')
    ? const _StuckImage(fail: true)
    : fakeThumbnail(url);

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('x'));
    registerFallbackValue(FaceSide.front);
    registerFallbackValue(
      ArtworkVariant(
        set: 'x',
        number: '1',
        languages: {'en': _print('x', '1')},
        isCurrent: false,
      ),
    );
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  group('FT-084 AC-3 — loupe sur la tuile', () {
    testWidgets('appears on hover only, at 3 px from the right', (
      tester,
    ) async {
      await _pump(tester, _state());
      expect(find.byKey(ForgeKeys.cardZoom(_kambal.key)), findsNothing);
      await _hover(tester, _tile(_kambal));
      final loupe = find.byKey(ForgeKeys.cardZoom(_kambal.key));
      expect(loupe, findsOneWidget);
      expect(tester.getSize(loupe), const Size(28, 28));
      expect(
        tester.getRect(_tile(_kambal)).right - tester.getRect(loupe).right,
        3,
      );
    });

    testWidgets('moves left of the low definition badge (34 px)', (
      tester,
    ) async {
      await _pump(tester, _state());
      await _hover(tester, _tile(_skyclave));
      final loupe = find.byKey(ForgeKeys.cardZoom(_skyclave.key));
      expect(
        tester.getRect(_tile(_skyclave)).right - tester.getRect(loupe).right,
        34,
      );
    });

    testWidgets('a click opens the view, not the printings panel', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      await _hover(tester, _tile(_kambal));
      await tester.tap(find.byKey(ForgeKeys.cardZoom(_kambal.key)));
      await tester.pump();
      verify(() => cubit.openZoom(_kambal.key)).called(1);
      verifyNever(() => cubit.openCard(any()));
    });

    testWidgets('tooltip « Agrandir · Espace » after 600 ms', (tester) async {
      await _pump(tester, _state());
      final mouse = await _hover(tester, _tile(_kambal));
      await mouse.moveTo(
        tester.getCenter(find.byKey(ForgeKeys.cardZoom(_kambal.key))),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining(zoomTooltipLabel), findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining(zoomTooltipLabel), findsOneWidget);
    });

    testWidgets('no magnifier on a card without image', (tester) async {
      await _pump(tester, _state());
      await _hover(tester, _tile(_blind));
      expect(find.byKey(ForgeKeys.cardZoom(_blind.key)), findsNothing);
    });

    testWidgets('no magnifier on a missing design', (tester) async {
      final missing = PreviewCard(
        key: const CardKey('otj-195'),
        originalKey: const CardKey('otj-195'),
        name: 'Baron Bertram Graywater',
        set: 'otj',
        number: '195',
        qty: 1,
        dfc: false,
        thumbnailUrl: Uri.parse('https://c/normal/otj-195.jpg'),
        oracleId: 'OB',
        missingDesign: 'Mon Baron',
      );
      await _pump(tester, _state(cards: [_kambal, missing]));
      await _hover(tester, _tile(missing));
      expect(find.byKey(ForgeKeys.cardZoom(missing.key)), findsNothing);
    });
  });

  group('FT-084 AC-4 — clavier et focus', () {
    testWidgets('Space opens the view on the hovered tile', (tester) async {
      final cubit = await _pump(tester, _state());
      await _hover(tester, _tile(_baron));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoom(_baron.key)).called(1);
    });

    testWidgets('Space opens the view on the focused tile', (tester) async {
      final cubit = await _pump(tester, _state());
      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        final inTile =
            ctx != null &&
            find
                .descendant(
                  of: _tile(_kambal),
                  matching: find.byElementPredicate((e) => e == ctx),
                )
                .evaluate()
                .isNotEmpty;
        if (inTile) break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoom(_kambal.key)).called(1);
    });

    testWidgets('Space with nothing hovered nor focused opens nothing', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verifyNever(() => cubit.openZoom(any()));
    });

    testWidgets('the Space guard refuses a focused text field', (tester) async {
      final field = FocusNode();
      final plain = FocusNode();
      addTearDown(field.dispose);
      addTearDown(plain.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: Column(
              children: [
                TextField(focusNode: field),
                Focus(focusNode: plain, child: const SizedBox(height: 10)),
              ],
            ),
          ),
        ),
      );
      field.requestFocus();
      await tester.pump();
      expect(zoomShortcutAllowed(), isFalse);
      plain.requestFocus();
      await tester.pump();
      expect(zoomShortcutAllowed(), isTrue);
    });

    testWidgets('in the view: Escape, Space, arrows, Enter', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_baron)));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      verify(() => cubit.zoomStep(1)).called(1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      verify(() => cubit.zoomStep(-1)).called(1);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      verify(() => cubit.changeZoomedPrinting()).called(1);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.closeZoom()).called(2);
    });

    testWidgets('↑ ↓ change the face of a double-faced card', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_tolvada)));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      verify(() => cubit.zoomFace(FaceSide.back)).called(1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      verify(() => cubit.zoomFace(FaceSide.front)).called(1);
    });

    testWidgets('Space closes even when a button of the view has focus', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      for (var i = 0; i < 10; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx != null &&
            find
                .descendant(
                  of: find.byKey(ForgeKeys.zoomChange),
                  matching: find.byElementPredicate((e) => e == ctx),
                )
                .evaluate()
                .isNotEmpty) {
          break;
        }
      }
      expect(
        _focusIn(find.byKey(ForgeKeys.zoomChange)),
        isTrue,
        reason: 'le Tab doit atteindre « Changer d\'impression »',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.closeZoom()).called(1);
      verifyNever(() => cubit.changeZoomedPrinting());
    });

    testWidgets('Escape closes the view before the printings panel', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(open: _swords.key, zoom: _zoomOn(_kambal)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      verify(() => cubit.closeZoom()).called(1);
      verifyNever(() => cubit.closeCard());
    });

    testWidgets('the arrows are disabled at the ends', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_swords)));
      expect(_inView(find.text('Carte 5 / 5')), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.zoomNext));
      await tester.pump();
      verifyNever(() => cubit.zoomStep(1));
      await tester.tap(find.byKey(ForgeKeys.zoomPrev));
      await tester.pump();
      verify(() => cubit.zoomStep(-1)).called(1);
    });

    testWidgets('a click on the background and ✕ close', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      await tester.tap(find.byKey(ForgeKeys.zoomClose));
      await tester.tapAt(const Offset(12, BrandBar.height + 12));
      verify(() => cubit.closeZoom()).called(2);
    });

    testWidgets('focus goes back to the origin tile on close', (tester) async {
      final states = StreamController<ForgeState>();
      addTearDown(states.close);
      final cubit = await _pump(tester, _state(), stream: states.stream);
      await _hover(tester, _tile(_kambal));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoom(_kambal.key)).called(1);
      states.add(_state(zoom: _zoomOn(_kambal)));
      await tester.pump();
      states.add(_state());
      await tester.pump();
      final ctx = FocusManager.instance.primaryFocus?.context;
      expect(ctx, isNotNull);
      expect(
        find.descendant(
          of: _tile(_kambal),
          matching: find.byElementPredicate((e) => e == ctx),
        ),
        findsOneWidget,
      );
    });
  });

  group('FT-084 AC-5 — contenu de la vue', () {
    testWidgets('a simple card: counter, title, code, infos, image', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      for (final text in [
        'Carte 1 / 5',
        'Kambal, Profiteering Mayor',
        'OTJ 211',
        'EN',
        'Impression',
        'Langue',
        'Anglais',
        'Artiste',
        'Artiste Kambal',
        'Exemplaires',
        '×1',
        'Image',
        'Scryfall png · 745 × 1040',
        "Changer d'impression",
        'Carte voisine',
        'Fermer',
      ]) {
        expect(_inView(find.text(text)), findsWidgets, reason: text);
      }
      expect(
        _inView(find.textContaining('Outlaws of Thunder Junction')),
        findsOneWidget,
      );
      expect(_inView(find.textContaining('2024')), findsOneWidget);
    });

    testWidgets('unknown artist and year are hidden', (tester) async {
      await _pump(tester, _state(zoom: _zoomOn(_baron)));
      expect(_inView(find.text('Artiste')), findsNothing);
      // set_name absent : le code d'édition, sans année.
      expect(_inView(find.text('OTJ')), findsOneWidget);
    });

    testWidgets('double face, back shown: face title and other face line', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_tolvada, face: FaceSide.back)));
      expect(_inView(find.text('The Broken Sky')), findsOneWidget);
      expect(_inView(find.text('Recto : Invasion of Tolvada')), findsOneWidget);
      expect(_inView(find.text('Recto')), findsOneWidget);
      expect(_inView(find.text('Verso')), findsOneWidget);
      expect(_inView(find.text('×2')), findsOneWidget);
    });

    testWidgets('double face, front shown: « Verso : … »', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_tolvada)));
      expect(_inView(find.text('Invasion of Tolvada')), findsOneWidget);
      expect(_inView(find.text('Verso : The Broken Sky')), findsOneWidget);
      await tester.tap(_inView(find.text('Verso')));
      await tester.pump();
      verify(() => cubit.zoomFace(FaceSide.back)).called(1);
    });

    testWidgets('a simple card has no face toggle', (tester) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      expect(_inView(find.text('Verso')), findsNothing);
    });

    testWidgets('low definition: label, badge and warning', (tester) async {
      await _pump(tester, _state(zoom: _zoomOn(_skyclave)));
      expect(_inView(find.text('Scryfall · basse définition')), findsOneWidget);
      expect(
        _inView(find.text(lowResTooltip(CardLanguage.fr))),
        findsOneWidget,
      );
      expect(_inView(find.text('Français')), findsOneWidget);
      expect(_inView(find.text('Skyclave Apparition')), findsOneWidget);
    });

    testWidgets('a Gatherer scan: « Gatherer », no low definition warning', (
      tester,
    ) async {
      final sharp = _card(
        'znr-39~fr',
        'Skyclave Apparition',
        oracle: 'OS',
        lang: CardLanguage.fr,
        large: [
          CardFace(
            side: FaceSide.front,
            imageUrl: Uri.parse('https://gatherer/znr-39-fr.png'),
            source: CardFace.gatherer,
          ),
        ],
      );
      await _pump(tester, _state(cards: [sharp], zoom: _zoomOn(sharp)));
      expect(_inView(find.textContaining('Gatherer')), findsOneWidget);
      expect(_inView(find.text(lowResTooltip(CardLanguage.fr))), findsNothing);
    });

    testWidgets('a custom design: « Perso · nom », « Design perso · W × H »', (
      tester,
    ) async {
      final design = Design(
        id: 'd1',
        name: 'Mon Kambal',
        oracleId: 'OK',
        cardName: 'Kambal, Profiteering Mayor',
        createdAt: DateTime(2026, 12, 7),
        frontPath: '/designs/d1.png',
        size: const ImageSize(744, 1039),
      );
      final perso = _kambal.withDesign(design);
      await _pump(tester, _state(cards: [perso], zoom: _zoomOn(perso)));
      expect(_inView(find.text('Perso · Mon Kambal')), findsOneWidget);
      expect(_inView(find.text('Design perso · 744 × 1039')), findsOneWidget);
      expect(_inView(find.text('Artiste')), findsNothing);
    });

    testWidgets('loading: blurred thumbnail and the loading pill', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal)), images: _stuckLarge);
      expect(_inView(find.text(zoomLoadingLabel)), findsOneWidget);
      expect(_inView(find.byType(ImageFiltered)), findsOneWidget);
      expect(_inView(find.text("Changer d'impression")), findsOneWidget);
    });

    testWidgets('failure: the thumbnail and the failure pill', (tester) async {
      await _pump(
        tester,
        _state(zoom: _zoomOn(_kambal)),
        images: _failingLarge,
      );
      await tester.pump();
      expect(_inView(find.text(zoomFailedLabel)), findsOneWidget);
      expect(_inView(find.byType(ImageFiltered)), findsNothing);
    });

    testWidgets('print colors: the large image is corrected like the grid', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal), printColors: true));
      final image = tester.widget<Image>(
        find
            .descendant(
              of: find.byKey(ForgeKeys.zoomImage),
              matching: find.byType(Image),
            )
            .last,
      );
      expect(image.image, isA<CorrectedImage>());
    });

    testWidgets('full size at 960 × 680, scaled by 0.85 at 800 × 600', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      expect(tester.getRect(find.byKey(ForgeKeys.zoomImage)).width, 380);
      await _pump(
        tester,
        _state(zoom: _zoomOn(_kambal)),
        size: const Size(800, 600),
      );
      expect(
        tester.getRect(find.byKey(ForgeKeys.zoomImage)).width,
        closeTo(380 * (800 - 48) / 888, 1),
      );
    });
  });

  group('FT-084 AC-6 — sans effet de bord', () {
    testWidgets('browsing calls only the zoom methods', (tester) async {
      final cubit = await _pump(
        tester,
        _state(open: _swords.key, zoom: _zoomOn(_kambal)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      verifyNever(() => cubit.openCard(any()));
      verifyNever(() => cubit.selectVariant(any()));
      verifyNever(() => cubit.closeCard());
      expect(find.byKey(ForgeKeys.printingsClose), findsOneWidget);
    });

    testWidgets('« Changer d\'impression » asks the Cubit', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      await tester.tap(find.byKey(ForgeKeys.zoomChange));
      await tester.pump();
      verify(() => cubit.changeZoomedPrinting()).called(1);
    });

    testWidgets('the tile shows the face kept in the state', (tester) async {
      final asked = <Uri>[];
      await _pump(
        tester,
        _state(flipped: {_tolvada.key}),
        images: (url) {
          asked.add(url);
          return fakeThumbnail(url);
        },
      );
      expect(asked, contains(_tolvada.backThumbnailUrl));
      expect(asked, isNot(contains(_tolvada.thumbnailUrl)));
    });

    testWidgets('the ⧉ badge asks the Cubit to flip', (tester) async {
      final cubit = await _pump(tester, _state());
      await tester.tap(find.byKey(ForgeKeys.cardFlip(_tolvada.key)));
      await tester.pump();
      verify(() => cubit.toggleFace(_tolvada.key)).called(1);
    });
  });

  group('FT-084 AC-7 — depuis la bande des impressions', () {
    ForgeState strip({ZoomSession? zoom}) =>
        _state(cards: [_kambal, _swords], open: _swords.key, zoom: zoom);

    Finder vignette(String key) => find.byKey(ValueKey('printing-$key'));

    testWidgets('a magnifier on the hovered printing opens without applying', (
      tester,
    ) async {
      final cubit = await _pump(tester, strip());
      await _hover(tester, vignette('sta-10'));
      final loupe = find.byKey(ForgeKeys.printingZoom(const CardKey('sta-10')));
      expect(loupe, findsOneWidget);
      await tester.tap(loupe);
      await tester.pump();
      verify(() => cubit.openZoomPrinting(const CardKey('sta-10'))).called(1);
      verifyNever(() => cubit.selectVariant(any()));
    });

    testWidgets('Space on the hovered printing opens it', (tester) async {
      final cubit = await _pump(tester, strip());
      await _hover(tester, vignette('cmr-41'));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoomPrinting(const CardKey('cmr-41'))).called(1);
    });

    testWidgets('printings mode: counter, « Non appliquée », actions', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        strip(
          zoom: const ZoomSession(
            mode: ZoomMode.printings,
            card: CardKey('who-212'),
            variant: CardKey('sta-10'),
          ),
        ),
      );
      // Ordre de la bande : la courante, puis le catalogue retourné
      // (PrintingCatalog.build) → who-212, cmr-41, sta-10.
      expect(_inView(find.text('Impression 3 / 3')), findsOneWidget);
      expect(_inView(find.text('Non appliquée')), findsOneWidget);
      expect(_inView(find.text('Impression voisine')), findsOneWidget);
      expect(_inView(find.text("Changer d'impression")), findsNothing);
      expect(find.bySemanticsLabel('Impression suivante'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.zoomUse));
      await tester.pump();
      verify(() => cubit.useZoomedPrinting()).called(1);
      await tester.tap(find.byKey(ForgeKeys.zoomReturn));
      await tester.pump();
      verify(() => cubit.closeZoom()).called(1);
    });

    testWidgets('Enter uses the printing', (tester) async {
      final cubit = await _pump(
        tester,
        strip(
          zoom: const ZoomSession(
            mode: ZoomMode.printings,
            card: CardKey('who-212'),
            variant: CardKey('sta-10'),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      verify(() => cubit.useZoomedPrinting()).called(1);
    });

    testWidgets('the selected printing: « Sélectionnée », no « Utiliser »', (
      tester,
    ) async {
      await _pump(
        tester,
        strip(
          zoom: const ZoomSession(
            mode: ZoomMode.printings,
            card: CardKey('who-212'),
            variant: CardKey('who-212'),
          ),
        ),
      );
      expect(_inView(find.text('Impression 1 / 3')), findsOneWidget);
      expect(_inView(find.text('Sélectionnée')), findsOneWidget);
      expect(find.byKey(ForgeKeys.zoomUse), findsNothing);
    });
  });

  group('FT-084 QA — corrections de fbd008b', () {
    testWidgets('Space prefers the hovered tile over the focused one', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      await _tabTo(tester, _kambal);
      await _hover(tester, _tile(_baron));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoom(_baron.key)).called(1);
      verifyNever(() => cubit.openZoom(_kambal.key));
    });

    testWidgets('Space on a focused tile with nothing hovered opens it', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      await _tabTo(tester, _baron);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoom(_baron.key)).called(1);
      verifyNever(() => cubit.openCard(any()));
    });

    testWidgets('a tile gone from under the pointer is not hovered anymore', (
      tester,
    ) async {
      final states = StreamController<ForgeState>();
      addTearDown(states.close);
      final cubit = await _pump(tester, _state(), stream: states.stream);
      // La dernière tuile : rien ne prend sa place sous le pointeur.
      await _hover(tester, _tile(_swords));
      final without = _state(
        cards: [_kambal, _baron, _blind, _tolvada, _skyclave],
      );
      when(() => cubit.state).thenReturn(without);
      states.add(without);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verifyNever(() => cubit.openZoom(any()));
    });

    testWidgets('a printing of a closed strip does not win over a tile', (
      tester,
    ) async {
      final states = StreamController<ForgeState>();
      addTearDown(states.close);
      final strip = _state(cards: [_kambal, _swords], open: _swords.key);
      final cubit = await _pump(tester, strip, stream: states.stream);
      final mouse = await _hover(
        tester,
        find.byKey(const ValueKey('printing-sta-10')),
      );
      // Échap sous le pointeur, puis le panneau d'une autre carte.
      final other = _state(cards: [_kambal, _swords], open: _kambal.key);
      when(() => cubit.state).thenReturn(other);
      states.add(_state(cards: [_kambal, _swords]));
      await tester.pump();
      states.add(other);
      await tester.pump();
      await mouse.moveTo(tester.getCenter(_tile(_kambal)));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      verify(() => cubit.openZoom(_kambal.key)).called(1);
      verifyNever(() => cubit.openZoomPrinting(any()));
    });

    testWidgets('holding Space neither toggles the view nor opens the panel', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      await _tabTo(tester, _baron);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      verifyNever(() => cubit.openZoom(any()));
      verifyNever(() => cubit.openCard(any()));
    });

    testWidgets('holding Space in the view does not close it', (tester) async {
      final cubit = await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      verifyNever(() => cubit.closeZoom());
    });

    testWidgets('the focus ring and magnifier follow the keyboard only', (
      tester,
    ) async {
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await _pump(tester, _state());
      await _tabTo(tester, _kambal);
      final loupe = find.byKey(ForgeKeys.cardZoom(_kambal.key));
      expect(loupe, findsOneWidget, reason: 'focus clavier visible');
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      await tester.pump();
      expect(loupe, findsNothing, reason: 'focus après un clic : invisible');
    });

    testWidgets('Tab stays inside the view', (tester) async {
      await _pump(tester, _state(zoom: _zoomOn(_tolvada)));
      for (var i = 0; i < 25; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusIn(find.byKey(ForgeKeys.zoomView)), isTrue, reason: '$i');
      }
    });

    testWidgets('loaded: the large image and the Gatherer size', (
      tester,
    ) async {
      final sharp = _card(
        'znr-39~fr',
        'Skyclave Apparition',
        oracle: 'OS',
        lang: CardLanguage.fr,
        large: [
          CardFace(
            side: FaceSide.front,
            imageUrl: Uri.parse('https://gatherer/znr-39-fr.png'),
            source: CardFace.gatherer,
          ),
        ],
      );
      await _pump(tester, _state(cards: [sharp], zoom: _zoomOn(sharp)));
      await _decodeFake(tester);
      await tester.pump();
      final image = find.descendant(
        of: find.byKey(ForgeKeys.zoomImage),
        matching: find.byType(RawImage),
      );
      expect(image, findsOneWidget);
      expect(_inView(find.text(zoomLoadingLabel)), findsNothing);
      expect(_inView(find.text('Gatherer · 1 × 1')), findsOneWidget);
    });

    testWidgets('a preloaded neighbour shows at once, without loading', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal)));
      await _decodeFake(tester);
      // Même arbre, autre état : la vue et son image sont réutilisées
      // (didUpdateWidget), comme sur ← →. Une seule frame.
      final next = MockForgeCubit();
      whenListen(
        next,
        const Stream<ForgeState>.empty(),
        initialState: _state(zoom: _zoomOn(_baron)),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: BlocProvider<ForgeCubit>.value(
            value: next,
            child: const ForgePage(thumbnailImage: fakeThumbnail),
          ),
        ),
      );
      expect(_inView(find.text('Baron Bertram Graywater')), findsOneWidget);
      expect(_inView(find.text(zoomLoadingLabel)), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.zoomImage),
          matching: find.byType(RawImage),
        ),
        findsOneWidget,
      );
    });

    testWidgets('print colors: the large image itself is corrected', (
      tester,
    ) async {
      await _pump(tester, _state(zoom: _zoomOn(_kambal), printColors: true));
      final view = tester.widget<CardZoomView>(find.byType(CardZoomView));
      expect(
        view.thumbnailImage(_kambal.large.first.imageUrl),
        isA<CorrectedImage>(),
      );
    });
  });

  test('FT-084 — the view counts only cards with an image', () {
    expect(_state().preview!.zoomStops, hasLength(5));
  });
}
