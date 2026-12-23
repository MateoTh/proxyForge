import 'package:bloc_test/bloc_test.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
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
import 'package:proxyforge/features/forge/presentation/widgets/card_fan.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-122 : l'éventail dans la grille, l'en-tête du panneau, « Aux N »,
/// le message, le clavier et le défilement (AC-8 à AC-13).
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

final _sol = _card('c21-263', 'Sol Ring');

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

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeVariant());
    registerFallbackValue(const CopyRef('x', 0));
  });

  group('FT-122 AC-8 — l’éventail', () {
    testWidgets('Eleven copies: one tile each, 30 px apart, ×11, legend', (
      tester,
    ) async {
      await _pump(tester, _state(_preview([_plains('otj-272', 11), _sol])));
      for (var i = 0; i < 11; i++) {
        expect(find.byKey(ForgeKeys.copyTile('OP', i)), findsOneWidget);
        expect(find.bySemanticsLabel('Plains, exemplaire ${i + 1}'), findsOne);
      }
      final x0 = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 0)));
      final x1 = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 1)));
      expect(x1.dx - x0.dx, 30);
      expect(x1.dy, x0.dy);
      expect(find.text('×11'), findsOneWidget);
      expect(find.text('Plains'), findsOneWidget, reason: 'nom une fois');
      // FT-125 (retour d'essai) : le badge ×11 dit le nombre ; un seul art,
      // son code seul.
      expect(find.text('OTJ 272'), findsOneWidget);
      expect(find.text('11 exemplaires · OTJ 272'), findsNothing);
      expect(find.byKey(ForgeKeys.copyModified('OP')), findsNothing);
      expect(find.byType(CardFan), findsOneWidget, reason: 'plus de cadre');
      expect(
        find.byKey(ForgeKeys.copyTile('c21-263', 0)),
        findsNothing,
        reason: 'une carte à 1 exemplaire reste une tuile simple',
      );
      expect(find.text('Sol Ring'), findsOneWidget);
    });

    // FT-125 (retour d'essai, pivot de FT-122 AC-9) : la grille est en flux,
    // la tuile suivante suit l'éventail à 12 px.
    testWidgets('At 1280 × 720, the next tile follows the fan', (tester) async {
      await _pump(tester, _state(_preview([_plains('otj-272', 11), _sol])));
      final fan = tester.getSize(find.byKey(ForgeKeys.copyFan('OP')));
      final tile = tester.getSize(find.byKey(ForgeKeys.copyTile('OP', 0)));
      expect(fan.width, closeTo(tile.width + 300, 1));
      final sol = tester.getTopLeft(find.byKey(const ValueKey('tile-c21-263')));
      final fanLeft = tester.getTopLeft(find.byKey(ForgeKeys.copyFan('OP')));
      expect(sol.dy, closeTo(fanLeft.dy, 1), reason: 'même rangée');
      expect(sol.dx - fanLeft.dx, closeTo(fan.width + 12, 2));
    });

    testWidgets('Three arts: legend in order, modified dot', (tester) async {
      await _pump(
        tester,
        _state(
          _preview([
            _plains('blb-262', 4),
            _plains('dsk-272', 3),
            _plains('otj-272', 4),
            _sol,
          ]),
        ),
      );
      expect(find.text('4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272'), findsOne);
      expect(find.byKey(ForgeKeys.copyModified('OP')), findsOneWidget);
      expect(find.byKey(ForgeKeys.copyTile('OP', 10)), findsOneWidget);
      // FT-134 (Q1) : le pied dit le compte des planches, plus « 1 carte
      // modifiée » ; le point « modifiée » reste.
      expect(find.text('1 carte modifiée'), findsNothing);
    });

    testWidgets('The open copy is lifted 10 px; a tap opens a copy', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('otj-272', 11), _sol],
            openCopy: const CopyRef('OP', 2),
            open: const CardKey('otj-272'),
          ),
        ),
      );
      final open = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 2)));
      final rest = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 1)));
      expect(rest.dy - open.dy, 10);
      await tester.tap(find.byKey(ForgeKeys.copyTile('OP', 10)));
      verify(() => cubit.openCopy('OP', 10)).called(1);
    });

    testWidgets('Double face: a badge on every copy, flipping one', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview([
            _card(
              'khm-114',
              'Valki, God of Lies',
              qty: 2,
              oracle: 'OV',
              dfc: true,
            ),
          ]),
        ),
      );
      expect(find.byKey(ForgeKeys.copyFlip('OV', 0)), findsOneWidget);
      expect(find.byKey(ForgeKeys.copyFlip('OV', 1)), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.copyFlip('OV', 0)));
      verify(() => cubit.toggleCopyFace(const CopyRef('OV', 0))).called(1);
    });
  });

  group('FT-122 AC-8 — états conservés dans l’éventail', () {
    final alter = Design(
      id: 'a1',
      name: 'Bolt alter',
      identity: 'OB',
      cardName: 'Lightning Bolt',
      createdAt: DateTime.utc(2026, 11, 1),
      frontPath: '/designs/a1-front.png',
      size: const ImageSize(644, 900),
    );
    PreviewCard bolt({int qty = 3, Design? design, String? missing}) {
      final c = _card('2ed-162', 'Lightning Bolt', qty: qty, oracle: 'OB');
      final withDesign = design == null ? c : c.withDesign(design);
      return missing == null
          ? withDesign
          : PreviewCard(
              key: c.key,
              originalKey: c.originalKey,
              name: c.name,
              set: c.set,
              number: c.number,
              qty: qty,
              dfc: false,
              thumbnailUrl: c.thumbnailUrl,
              identity: 'OB',
              missingDesign: missing,
            );
    }

    testWidgets('H3 : un exemplaire en design perso, légende et Perso', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          _preview([bolt(), bolt(qty: 1, design: alter)])
              .copyWith(designs: DesignLibrary([alter])),
        ),
      );
      expect(find.text('3 × 2ED 162 · 1 × Bolt alter'), findsOneWidget);
      expect(find.text('Perso'), findsOneWidget);
    });

    testWidgets('FT-099 : une image manquante garde sa puce', (tester) async {
      await _pump(
        tester,
        _state(_preview([bolt(qty: 4, missing: 'Bolt alter')])),
      );
      expect(find.text('Image manquante'), findsOneWidget);
      expect(find.byKey(ForgeKeys.copyTile('OB', 3)), findsOneWidget);
    });

    testWidgets('FT-077 : indicateur des designs ; dépôt sur une tranche', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview([bolt(qty: 4)]).copyWith(designs: DesignLibrary([alter])),
        ),
      );
      expect(
        find.byKey(ForgeKeys.designCount(const CardKey('2ed-162'))),
        findsOneWidget,
      );
      when(() => cubit.dropDesignOnCopy(any(), any())).thenAnswer((_) async {});
      tester
          .widget<DropTarget>(find.byKey(ForgeKeys.copyDrop('OB', 2)))
          .onDragDone!(
        DropDoneDetails(
          files: [DropItemFile('/u/bolt-alter.png')],
          localPosition: Offset.zero,
          globalPosition: Offset.zero,
        ),
      );
      verify(
        () =>
            cubit.dropDesignOnCopy(const CopyRef('OB', 2), '/u/bolt-alter.png'),
      ).called(1);
    });
  });

  group('FT-122 AC-9 — resserrement et passage à la ligne', () {
    testWidgets('Thirty copies at 800 × 600 tighten on one row', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(_preview([_plains('otj-272', 30)])),
        size: const Size(800, 600),
      );
      final first = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 0)));
      final last = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 29)));
      expect(last.dy, first.dy, reason: 'une seule rangée');
      final step = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 1)));
      expect(step.dx - first.dx, lessThan(30));
      expect(step.dx - first.dx, greaterThanOrEqualTo(12));
    });

    testWidgets('Ninety copies at 800 × 600 go to the next row', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(_preview([_plains('otj-272', 90)])),
        size: const Size(800, 600),
      );
      final first = tester.getTopLeft(find.byKey(ForgeKeys.copyTile('OP', 0)));
      final last = tester.getTopLeft(
        find.byKey(ForgeKeys.copyTile('OP', 89), skipOffstage: false),
      );
      expect(last.dy, greaterThan(first.dy));
      for (var i = 1; i < 90; i++) {
        final a = tester.getTopLeft(
          find.byKey(ForgeKeys.copyTile('OP', i - 1), skipOffstage: false),
        );
        final b = tester.getTopLeft(
          find.byKey(ForgeKeys.copyTile('OP', i), skipOffstage: false),
        );
        if (a.dy == b.dy) expect(b.dx - a.dx, greaterThanOrEqualTo(12));
      }
      expect(find.text('×90'), findsOneWidget);
    });
  });

  group('FT-122 AC-10 — en-tête du panneau', () {
    testWidgets('Navigation, « Appliquer aux 11 exemplaires », no counter', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('blb-262', 1), _plains('otj-272', 10), _sol],
            openCopy: const CopyRef('OP', 2),
            open: const CardKey('otj-272'),
          ),
        ),
      );
      expect(
        find.text('Exemplaire 3 sur 11', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.copyNext));
      verify(() => cubit.stepCopy(1)).called(1);
      await tester.tap(find.byKey(ForgeKeys.copyPrev));
      verify(() => cubit.stepCopy(-1)).called(1);
      expect(find.text('Appliquer aux 11 exemplaires'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.applyAll));
      verify(cubit.applyToAllCopies).called(1);
      expect(find.text('Appliquer à'), findsNothing);
      expect(find.text('Tout regrouper'), findsNothing);
      expect(find.textContaining('· groupe'), findsNothing);
    });

    testWidgets('Disabled when every copy carries the art', (tester) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('otj-272', 11), _sol],
            openCopy: const CopyRef('OP', 0),
            open: const CardKey('otj-272'),
          ),
        ),
      );
      await tester.tap(find.byKey(ForgeKeys.applyAll), warnIfMissed: false);
      verifyNever(cubit.applyToAllCopies);
    });

    testWidgets('A card in one copy: no navigation, no « Appliquer aux »', (
      tester,
    ) async {
      await _pump(tester, _state(_preview([_sol], open: _sol.key)));
      // FT-134 : « Exemplaires » et son compteur sont dans la ligne des
      // filtres ; pas de navigation « Exemplaire k sur N ».
      expect(
        find.textContaining('Exemplaire ', findRichText: true),
        findsNothing,
      );
      expect(find.textContaining('Appliquer aux'), findsNothing);
    });

    testWidgets('« Aux 11 » on a hovered printing applies it to all', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('blb-262', 1), _plains('otj-272', 10), _sol],
            openCopy: const CopyRef('OP', 0),
            open: const CardKey('blb-262'),
          ),
        ),
      );
      expect(find.text('Aux 11'), findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await mouse.moveTo(
        tester.getCenter(find.byKey(const ValueKey('printing-dsk-277'))),
      );
      await tester.pump();
      expect(find.text('Aux 11'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Appliquer à tous les exemplaires'),
        findsOneWidget,
      );
      final aux = find.byKey(ForgeKeys.applyAllOn(const CardKey('dsk-277')));
      final node = tester.getSemantics(aux);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      verify(() => cubit.applyVariantToAll(any())).called(1);
      await tester.tap(aux);
      verify(() => cubit.applyVariantToAll(any())).called(1);
    });
  });

  group('FT-122 AC-11 — retour visuel et message', () {
    testWidgets('Message with Annuler, gone after 6 s', (tester) async {
      final before = _preview([
        _plains('blb-262', 4),
        _plains('dsk-272', 3),
        _plains('otj-272', 4),
      ]);
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('blb-262', 11)],
            undo: PreviewUndo(
              kind: PreviewUndoKind.appliedToAll,
              name: 'Plains',
              qty: 11,
              code: 'BLB 262',
              previousText: '',
              previous: before,
            ),
          ),
        ),
      );
      expect(
        find.text('BLB 262 appliquée aux 11 exemplaires de Plains'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.undoButton));
      verify(cubit.undoPreview).called(1);
      await tester.pump(const Duration(seconds: 6));
      verify(cubit.dismissUndo).called(1);
    });

    // FT-128 (pivot annoncé) : le contour de 300 ms de FT-122 AC-11 est
    // remplacé par la vague MA1 (fan_motion_test) ; ici, dans la vraie
    // page, plus aucun contour ni marqueur après « Appliquer aux N ».
    testWidgets('After applying to all: no outline, the wave runs (FT-128)', (
      tester,
    ) async {
      final before = _state(
        _preview(
          [_plains('blb-262', 4), _plains('otj-272', 7)],
          openCopy: const CopyRef('OP', 0),
          open: const CardKey('blb-262'),
        ),
      );
      final after = _state(
        _preview(
          [_plains('blb-262', 11)],
          openCopy: const CopyRef('OP', 0),
          open: const CardKey('blb-262'),
          undo: PreviewUndo(
            kind: PreviewUndoKind.appliedToAll,
            name: 'Plains',
            qty: 11,
            code: 'BLB 262',
            previousText: '',
            previous: before.preview!,
          ),
        ),
      );
      await _pump(tester, before, stream: Stream.value(after));
      await tester.pump();
      expect(find.byKey(ForgeKeys.copyFlash('OP')), findsNothing);
      for (var i = 1; i < 11; i++) {
        expect(find.byKey(ForgeKeys.copyOutline('OP', i)), findsNothing);
      }
      expect(find.byKey(ForgeKeys.copyArt('OP', 10)), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
    });
  });

  group('FT-122 AC-12 — clavier', () {
    testWidgets('→ and ← step through the copies; Échap closes', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('otj-272', 11), _sol],
            openCopy: const CopyRef('OP', 10),
            open: const CardKey('otj-272'),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      verify(() => cubit.stepCopy(1)).called(1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      verify(() => cubit.stepCopy(-1)).called(1);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      verify(cubit.closeCard).called(1);
    });

    testWidgets('No effect while the large card view is open', (tester) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview(
            [_plains('otj-272', 11), _sol],
            openCopy: const CopyRef('OP', 3),
            open: const CardKey('otj-272'),
          ).copyWith(
            zoom: const ZoomSession(
              mode: ZoomMode.cards,
              card: CardKey('otj-272'),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      verifyNever(() => cubit.stepCopy(any()));
    });
  });

  group('FT-122 AC-13 — défilement', () {
    testWidgets('The open fan is scrolled above the panel at 800 × 600', (
      tester,
    ) async {
      final cards = [
        for (var i = 1; i <= 15; i++) _card('aaa-$i', 'Card $i'),
        _plains('otj-272', 11),
      ];
      final closed = _state(_preview(cards));
      final opened = _state(
        _preview(
          cards,
          openCopy: const CopyRef('OP', 5),
          open: const CardKey('otj-272'),
        ),
      );
      await _pump(
        tester,
        closed,
        size: const Size(800, 600),
        stream: Stream.value(opened),
      );
      final before = tester.getRect(find.byKey(ForgeKeys.copyFan('OP')));
      await tester.pumpAndSettle();
      final panel = tester.getTopLeft(find.byKey(ForgeKeys.printingsPanel));
      final bar = tester.getRect(find.byKey(ForgeKeys.previewBar));
      final fan = tester.getRect(find.byKey(ForgeKeys.copyFan('OP')));
      expect(before.top, greaterThan(panel.dy), reason: 'caché au départ');
      // Le haut de l'éventail (exemplaire soulevé compris) en haut de la
      // zone visible : le panneau n'en cache que le bas (limite de la
      // maquette à 800 × 600).
      expect(fan.top - 10, greaterThanOrEqualTo(bar.bottom));
      // FT-123 : panneau de 360 ; à 800 × 600 il reste ~35 px de grille
      // au-dessus de lui (40 avant), le haut de l'éventail reste visible.
      expect(fan.top + 20, lessThan(panel.dy));
    });
  });
}
