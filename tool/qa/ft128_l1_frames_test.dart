// FT-128 L1 : enregistrements du lot « choix des arts » (MA1 à MA4, MA11),
// image par image à 60 i/s sur l'horloge des tests (durées exactes), dans la
// vraie page (desktop 1280 × 720, téléphone 390 × 844), sombre et clair,
// mouvement normal et « moins de mouvement ».
//
// Scénario : ouvrir l'exemplaire 1 (MA2, contour et levée MA4, la grille
// remonte), survoler une impression (MA11, desktop), « Appliquer aux 4 »
// (vague MA1), exemplaire suivant (MA4, la bande glisse), replier
// « Impressions » (MA3), fermer (MA2).
//
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft128_l1_frames_test.dart`) ; il écrit les images
// dans `--dart-define=FRAMES=…` (par défaut build/ft128-frames/) ; le
// script tool/qa/ft128_encode.sh en fait des MP4 dans
// refs/micro-animations/qa/l1/.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _imgDir = 'refs/maquette/agrandir-img';
const _frames = String.fromEnvironment(
  'FRAMES',
  defaultValue: 'build/ft128-frames',
);

/// Une image par 1/60 s.
const _frame = Duration(microseconds: 16667);

final _images = <String, MemoryImage>{};

ImageProvider _thumb(Uri url) {
  final name = url.pathSegments.last.replaceAll('-', '_');
  return _images.putIfAbsent(name, () {
    final file = File('$_imgDir/$name');
    return MemoryImage(
      (file.existsSync() ? file : File('$_imgDir/2ed_162.jpg'))
          .readAsBytesSync(),
    );
  });
}

PreviewCard _bolt(String set, String number, int qty) => PreviewCard(
  key: CardKey('$set-$number'),
  originalKey: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  set: set,
  number: number,
  qty: qty,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  identity: 'O-bolt',
);

PreviewCard _other(String set, String number, String name) => PreviewCard(
  key: CardKey('$set-$number'),
  originalKey: CardKey('$set-$number'),
  name: name,
  set: set,
  number: number,
  qty: 1,
  dfc: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  identity: 'O-$set$number',
);

Printing _printing(String set, String number) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: 'Christopher Rush',
  frameEffects: const [],
  releasedAt: DateTime(2021),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

final _catalog = {
  'O-bolt': [
    _printing('2ed', '162'),
    _printing('clb', '758'),
    _printing('m21', '127'),
    _printing('sta', '42'),
    _printing('c21', '336'),
    _printing('war', '94'),
  ],
};

final _others = [
  _other('otj', '211', 'Kambal, Profiteering Mayor'),
  _other('otj', '195', 'Baron Bertram Graywater'),
  _other('khm', '114', 'Valki, God of Lies'),
  _other('cmr', '319', 'Jeweled Lotus'),
];

PreviewState _preview(
  List<PreviewCard> bolts, {
  int? copy,
  CardKey? open,
  PreviewUndo? undo,
}) => PreviewState(
  summary: const RunSummary(lineCount: 5, cardCount: 8),
  cards: [..._others, ...bolts],
  open: open,
  openCopy: copy == null ? null : CopyRef('O-bolt', copy),
  catalogs: _catalog,
  printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
  undo: undo,
);

ForgeState _state(
  PreviewState preview, {
  Set<ArtCategory> collapsed = const {},
}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: preview,
      collapsed: collapsed,
    );

/// Les étapes du scénario : l'état, ou un geste, puis la durée filmée.
List<(String, ForgeState?, Duration)> _script() {
  final closed = _preview([_bolt('2ed', '162', 4)]);
  final open = _preview(
    [_bolt('2ed', '162', 4)],
    copy: 0,
    open: const CardKey('2ed-162'),
  );
  final applied = _preview(
    [_bolt('clb', '758', 4)],
    copy: 0,
    open: const CardKey('clb-758'),
    undo: PreviewUndo(
      kind: PreviewUndoKind.appliedToAll,
      name: 'Lightning Bolt',
      qty: 4,
      code: 'CLB 758',
      previousText: '',
      previous: open,
    ),
  );
  final next = _preview(
    [_bolt('clb', '758', 4)],
    copy: 1,
    open: const CardKey('clb-758'),
  );
  const pause = Duration(milliseconds: 500);
  return [
    ('repos', _state(closed), const Duration(milliseconds: 300)),
    ('ouvrir', _state(open), const Duration(milliseconds: 700)),
    ('survol', null, pause),
    ('appliquer', _state(applied), const Duration(milliseconds: 900)),
    ('suivant', _state(next), const Duration(milliseconds: 600)),
    (
      'replier',
      _state(next, collapsed: {ArtCategory.printings}),
      const Duration(milliseconds: 700),
    ),
    ('fermer', _state(closed), const Duration(milliseconds: 600)),
  ];
}

final _boundary = GlobalKey();

Future<void> _record(
  WidgetTester tester, {
  required String name,
  required bool phone,
  required Brightness brightness,
  required bool reduced,
}) async {
  final size = phone ? const Size(390, 844) : const Size(1280, 720);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (reduced) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final script = _script();
  final states = StreamController<ForgeState>();
  addTearDown(states.close);
  final cubit = _MockCubit();
  whenListen(cubit, states.stream, initialState: script.first.$2!);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        brightness,
      ).copyWith(platform: phone ? TargetPlatform.iOS : TargetPlatform.macOS),
      builder: (context, child) =>
          RepaintBoundary(key: _boundary, child: child),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone
            ? MobileForgePage(
                thumbnailImage: _thumb,
                isWeb: false,
                onHome: () {},
              )
            : ForgePage(thumbnailImage: _thumb),
      ),
    ),
  );
  // Toutes les images décodées avant de filmer.
  final context = tester.element(find.byType(MaterialApp));
  for (final p in _catalog['O-bolt']!) {
    _thumb(p.thumbnailUrl!);
  }
  for (final c in _others) {
    _thumb(c.thumbnailUrl!);
  }
  await tester.runAsync(() async {
    for (final image in _images.values) {
      await precacheImage(image, context);
    }
  });
  await tester.pump(const Duration(milliseconds: 100));

  final dir = Directory('$_frames/$name')..createSync(recursive: true);
  for (final f in dir.listSync()) {
    f.deleteSync();
  }
  var n = 0;
  Future<void> film(Duration length) async {
    final count = (length.inMicroseconds / _frame.inMicroseconds).round();
    for (var i = 0; i < count; i++) {
      await tester.pump(_frame);
      await tester.runAsync(() async {
        final boundary =
            _boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/${(n++).toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  }

  TestGesture? mouse;
  for (final (step, state, length) in script) {
    if (state != null && step != 'repos') {
      states.add(state);
      await tester.pump();
    }
    if (step == 'survol' && !phone) {
      mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(
        tester.getCenter(find.byKey(const ValueKey('printing-m21-127'))),
      );
    }
    if (step == 'appliquer' && mouse != null) {
      await mouse.moveTo(const Offset(5, 5));
    }
    await film(length);
  }
  await mouse?.removePointer();
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(() async {
    await loadBundledFonts();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
  });

  for (final phone in [false, true]) {
    for (final b in Brightness.values) {
      for (final reduced in [false, true]) {
        final name =
            '${phone ? '390x844' : '1280x720'}-${b.name}'
            '${reduced ? '-moins-de-mouvement' : ''}';
        testWidgets('L1 $name', (tester) async {
          await _record(
            tester,
            name: name,
            phone: phone,
            brightness: b,
            reduced: reduced,
          );
        });
      }
    }
  }
}
