// FT-134 : exemplaires et retrait d'une carte dans le choix des arts
// (maquette refs/quantites-choix-des-arts, écrans QB1 à QB9). Le deck de la
// maquette (deck-test.txt, 20 lignes, 22 cartes, 3 planches) : desktop
// 960 × 680 (QB1 sombre et clair, QB2 à QB5), 1280 × 720 et 800 × 600 (QB2,
// Q7), QB2 dans les quatre autres jeux ; téléphone 390 × 844 (QB6, QB7,
// QB9) et web étroit (QB8).
// Les images sont celles de la maquette : la capture vérifie le thème et la
// mise en page, pas le catalogue.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft134_quantites_captures_test.dart`), il écrit dans
// refs/quantites-choix-des-arts/qa/app/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../test/support/fixtures.dart';
import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/quantites-choix-des-arts/qa/app',
);

const _games = [
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
];

/// Le deck de la maquette : (nom, édition, numéro, quantité, double face,
/// identité).
const _deck = [
  ('Kambal, Profiteering Mayor', 'otj', '211', 1, false, 'O-kambal'),
  ('Baron Bertram Graywater', 'otj', '195', 1, false, 'O-baron'),
  ('Lightning Bolt', '2ed', '162', 4, false, 'O-bolt'),
  ('Valki, God of Lies', 'khm', '114', 1, true, 'O-valki'),
  ('Adrix and Nev, Twincasters', 'c21', '336', 2, false, 'O-adrix'),
  ('Nadier’s Nightblade', 'cmm', '641', 1, false, 'O-nadier'),
  ('Jeweled Lotus', 'cmr', '319', 1, false, 'O-lotus'),
  ('Arcane Signet', 'cmr', '297', 1, false, 'O-signet'),
  ('Command Tower', 'cmr', '350', 1, false, 'O-tower'),
  ('Hunted Horror', 'clb', '758', 1, false, 'O-horror'),
  ('Raise the Alarm', 'cmr', '41', 1, false, 'O-alarm'),
  ('Blood Artist', 'avr', '86', 1, false, 'O-artist'),
  ('Zulaport Cutthroat', 'bfz', '126', 1, false, 'O-zulaport'),
  ('Vito, Thorn of the Dusk Rose', 'm21', '127', 1, false, 'O-vito'),
  ('Divine Arrow', 'iko', '9', 1, false, 'O-arrow'),
  ('Mayhem Devil', 'war', '204', 1, false, 'O-devil'),
  ('Judith, the Scourge Diva', 'rna', '185', 1, false, 'O-judith'),
  ('Kaya’s Ghostform', 'war', '94', 1, false, 'O-kaya'),
];

final _nadier = [
  for (final c
      in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

String _local(Printing p) =>
    '${p.set}_${p.number}'.toLowerCase().replaceAll('-', '_');

final _byUrl = {
  for (final p in _nadier) ...{
    ?p.thumbnailUrl?.pathSegments.last: _local(p),
    for (final f in p.faces) f.imageUrl.pathSegments.last: _local(p),
  },
};

Printing _printing(String name, String set, String number, int year) =>
    Printing(
      set: set,
      setName: set.toUpperCase(),
      number: number,
      lang: 'en',
      name: name,
      printedName: null,
      artist: 'Christopher Rush',
      frameEffects: const [],
      releasedAt: DateTime(year),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
      layout: 'normal',
    );

final _catalogs = {
  'O-bolt': [
    _printing('Lightning Bolt', '2ed', '162', 1993),
    _printing('Lightning Bolt', 'sta', '42', 2021),
    _printing('Lightning Bolt', '2x2', '117', 2022),
    _printing('Lightning Bolt', 'm11', '149', 2010),
  ],
  'O-nadier': _nadier,
  'O-valki': [_printing('Valki, God of Lies', 'khm', '114', 2021)],
};

PreviewCard _card((String, String, String, int, bool, String) e, {int? qty}) {
  final (name, set, number, q, dfc, identity) = e;
  return PreviewCard(
    key: CardKey('$set-$number'),
    originalKey: CardKey('$set-$number'),
    name: name,
    set: set,
    number: number,
    qty: qty ?? q,
    dfc: dfc,
    thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
    backThumbnailUrl: dfc
        ? Uri.parse('https://c/normal/${set}_$number.jpg')
        : null,
    identity: identity,
  );
}

SheetFill _fill(int cards) => SheetFill(
  cards: cards,
  perSheet: 9,
  sheets: (cards + 8) ~/ 9,
  free: (9 - cards % 9) % 9,
  paper: 'A4',
);

/// L'Aperçu de la maquette ; [bolt] exemplaires de Lightning Bolt, sans
/// les cartes de [removed].
PreviewState _preview({
  int bolt = 4,
  Set<String> removed = const {},
  CardKey? open,
  CopyRef? openCopy,
  PreviewUndo? undo,
}) {
  final cards = [
    for (final e in _deck)
      if (!removed.contains(e.$6))
        _card(e, qty: e.$6 == 'O-bolt' ? bolt : null),
  ];
  final total = cards.fold(0, (n, c) => n + c.qty);
  return PreviewState(
    summary: RunSummary(lineCount: cards.length + 2, cardCount: total),
    cards: cards,
    catalogs: _catalogs,
    open: open,
    openCopy: openCopy,
    printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
    undo: undo,
    fill: _fill(total),
  );
}

PreviewUndo _removed(String name, int qty, String code) => PreviewUndo(
  kind: PreviewUndoKind.removed,
  name: name,
  qty: qty,
  code: code,
  previousText: '…',
  previous: _preview(),
);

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

const _blade = CardKey('cmm-641');
const _bolt = CardKey('2ed-162');
const _valki = CardKey('khm-114');

final _qb1 = _state(_preview(open: _blade));
final _qb2 = _state(
  _preview(open: _bolt, openCopy: const CopyRef('O-bolt', 1)),
);
final _qb3 = _state(
  _preview(bolt: 5, open: _bolt, openCopy: const CopyRef('O-bolt', 4)),
);
final _qb4 = _state(_preview(open: _valki));
final _qb5 = _state(
  _preview(
    removed: {'O-nadier'},
    undo: _removed('Nadier’s Nightblade', 1, 'CMM 641'),
  ),
);
final _qb9 = _state(
  _preview(
    removed: {'O-bolt'},
    undo: _removed('Lightning Bolt', 4, '2ED 162'),
  ),
);

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final last = url.pathSegments.last;
  final file = _byUrl[last] != null ? '${_byUrl[last]}.jpg' : last;
  return MemoryImage(
    _bytes.putIfAbsent(
      file,
      () => File('$_imgDir/$file').existsSync()
          ? File('$_imgDir/$file').readAsBytesSync()
          : File('$_imgDir/2ed_162.jpg').readAsBytesSync(),
    ),
  );
}

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name, double ratio) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _desktop(
  WidgetTester tester, {
  required String name,
  required ForgeState state,
  GameId game = GameId.magic,
  Brightness brightness = Brightness.dark,
  Size size = const Size(960, 680),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (_) async => null,
  );
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        brightness,
        game: game,
      ).copyWith(platform: TargetPlatform.macOS),
      builder: (context, child) => GameScope(
        game: game,
        games: _games,
        onSelect: (_) {},
        child: RepaintBoundary(key: _key, child: child),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await _shoot(tester, name, 1);
  expect(tester.takeException(), isNull);
  // Laisse expirer le message de 6 s.
  await tester.pump(const Duration(seconds: 7));
}

Future<void> _phone(
  WidgetTester tester, {
  required String name,
  required ForgeState state,
  bool web = false,
  Brightness brightness = Brightness.dark,
}) async {
  const size = Size(390, 844);
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  if (!web) {
    tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
    tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  }
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        brightness,
      ).copyWith(platform: web ? TargetPlatform.android : TargetPlatform.iOS),
      builder: (context, child) => GameScope(
        game: GameId.magic,
        games: _games,
        onSelect: (_) {},
        child: RepaintBoundary(key: _key, child: child),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: _thumb,
          isWeb: web,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await _shoot(tester, name, 1);
  expect(tester.takeException(), isNull);
  await tester.pump(const Duration(seconds: 7));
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
    Directory(_out).createSync(recursive: true);
  });

  for (final (name, state, brightness) in [
    ('qb1-un-exemplaire-dark', _qb1, Brightness.dark),
    ('qb1c-un-exemplaire-light', _qb1, Brightness.light),
    ('qb2-quatre-exemplaires-dark', _qb2, Brightness.dark),
    ('qb3-apres-plus-dark', _qb3, Brightness.dark),
    ('qb4-deux-cotes-dark', _qb4, Brightness.dark),
    ('qb5-retiree-dark', _qb5, Brightness.dark),
  ]) {
    testWidgets('960x680 $name', (tester) async {
      await _desktop(
        tester,
        name: '960x680-$name',
        state: state,
        brightness: brightness,
      );
    });
  }

  for (final size in const [Size(1280, 720), Size(800, 600)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('$tag qb2', (tester) async {
      await _desktop(
        tester,
        name: '$tag-qb2-quatre-exemplaires-dark',
        state: _qb2,
        size: size,
      );
    });
  }

  for (final game in _games.skip(1)) {
    testWidgets('960x680 qb2 ${game.name}', (tester) async {
      await _desktop(
        tester,
        name: '960x680-qb2-${game.name}-dark',
        state: _qb2,
        game: game,
      );
    });
  }

  for (final (name, state, web) in [
    ('qb6-telephone-quatre-dark', _qb2, false),
    ('qb7-telephone-deux-cotes-dark', _qb4, false),
    ('qb8-web-etroit-apres-plus-dark', _qb3, true),
    ('qb9-telephone-retiree-dark', _qb9, false),
  ]) {
    testWidgets('390x844 $name', (tester) async {
      await _phone(tester, name: '390x844-$name', state: state, web: web);
    });
  }
}
