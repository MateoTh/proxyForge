// FT-139 : « Côtés à imprimer », carte par carte (maquette
// refs/deux-cotes-par-carte, écrans DC1 à DC14). Bureau 1280 × 720 (DC1 à
// DC8), 960 × 680 (DC12, DC13, ligne à trois filtres), 880 et 740 (DC14) ;
// téléphone 390 × 844 (DC9 à DC11), petit téléphone et web étroit ; les
// mêmes en anglais pour les écrans qui portent du texte.
// Les images sont celles de la maquette (Delver of Secrets n'y est pas : une
// autre carte la remplace) : la capture vérifie le thème et la mise en page,
// pas le catalogue.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft139_deux_cotes_captures_test.dart`), il écrit dans
// refs/deux-cotes-par-carte/qa/app/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/deux-cotes-par-carte/qa/app',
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
  ('Delver of Secrets', 'isd', '51', 1, true, 'O-delver'),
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

Printing _printing(
  String name,
  String set,
  String number,
  int year, {
  String artist = 'Yongjae Choi',
  bool fullArt = false,
}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: name,
  printedName: null,
  artist: artist,
  frameEffects: const [],
  releasedAt: DateTime(year),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
  layout: 'normal',
  fullArt: fullArt,
);

final _catalogs = {
  'O-bolt': [
    _printing('Lightning Bolt', '2ed', '162', 1993),
    _printing('Lightning Bolt', 'sta', '42', 2021),
  ],
  'O-valki': [_printing('Valki, God of Lies', 'khm', '114', 2021)],
};

/// Douze impressions, dont une pleine illustration : la ligne à trois
/// filtres (Q4).
final _crowded = {
  ..._catalogs,
  'O-valki': [
    _printing('Valki, God of Lies', 'khm', '114', 2021),
    for (var i = 0; i < 11; i++)
      _printing(
        'Valki, God of Lies',
        i.isEven ? 'khm' : 'sld',
        '${300 + i}',
        2021,
        artist: 'Artist $i',
        fullArt: i == 3,
      ),
  ],
};

/// Les mêmes sans pleine illustration : la ligne à deux filtres de DC14.
final _twoFilters = {
  ..._catalogs,
  'O-valki': [
    for (final (set, number) in const [('khm', '114'), ('sld', '310')])
      _printing('Valki, God of Lies', set, number, 2021, artist: 'Artist $set'),
  ],
};

PreviewState _preview({
  int valki = 1,
  TwoSidedPrint? sides,
  CardKey? open,
  Map<String, List<Printing>>? catalogs,
  bool last = false,
}) {
  // Q8 : un seul exemplaire de Valki fait exception, le premier ou le
  // dernier ([last]).
  List<PreviewCard> split(PreviewCard card) {
    if (card.identity != 'O-valki' || sides == null) return [card];
    final marked = card.withSides(sides).withQty(1);
    if (card.qty == 1) return [marked];
    final others = card.withQty(card.qty - 1);
    return last ? [others, marked] : [marked, others];
  }

  final cards = [
    for (final (name, set, number, qty, dfc, identity) in _deck)
      ...split(
        PreviewCard(
          key: CardKey('$set-$number'),
          originalKey: CardKey('$set-$number'),
          name: name,
          set: set,
          number: number,
          qty: identity == 'O-valki' ? valki : qty,
          dfc: dfc,
          thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
          backThumbnailUrl: dfc
              ? Uri.parse('https://c/normal/${set}_$number.jpg')
              : null,
          identity: identity,
        ),
      ),
  ];
  final total = cards.fold(0, (n, c) => n + c.qty);
  return PreviewState(
    summary: RunSummary(lineCount: cards.length + 2, cardCount: total),
    cards: cards,
    catalogs: catalogs ?? _catalogs,
    open: open == _valki ? PreviewCard.keyFor(_valki, sides) : open,
    openCopy: open == _valki && valki > 1 ? const CopyRef('O-valki', 0) : null,
    printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
    fill: SheetFill(
      cards: total,
      perSheet: 9,
      sheets: (total + 8) ~/ 9,
      free: (9 - total % 9) % 9,
      paper: 'A4',
    ),
  );
}

ForgeState _state(
  PreviewState preview, {
  TwoSidedPrint deck = TwoSidedPrint.both,
}) =>
    ForgeState(
      settings: ForgeSettings(
        outputDir: '/out',
        model: 'upscayl-standard-4x',
        print: PrintSettings(twoSided: deck),
      ),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: preview,
    );

const _bolt = CardKey('2ed-162');
const _valki = CardKey('khm-114');

final _default = _state(_preview(valki: 2, open: _valki));
final _front = _state(
  _preview(valki: 2, open: _valki, sides: TwoSidedPrint.front),
);
final _oneSide = _state(_preview(open: _bolt));
final _gridFront = _state(_preview(sides: TwoSidedPrint.front));
final _gridBack = _state(_preview(sides: TwoSidedPrint.back));
final _deckFront = _state(
  _preview(valki: 2, open: _valki, sides: TwoSidedPrint.both),
  deck: TwoSidedPrint.front,
);
final _gridBoth = _state(
  _preview(sides: TwoSidedPrint.both),
  deck: TwoSidedPrint.front,
);
final _gridFan = _state(_preview(valki: 3, sides: TwoSidedPrint.front));
final _gridFanLast = _state(
  _preview(valki: 3, sides: TwoSidedPrint.front, last: true),
);
final _phoneMixed = _state(_preview(valki: 2, sides: TwoSidedPrint.back));
final _three = _state(_preview(valki: 2, open: _valki, catalogs: _crowded));
final _two = _state(_preview(valki: 2, open: _valki, catalogs: _twoFilters));
final _one = _state(_preview(open: _valki));

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final file = url.pathSegments.last;
  return MemoryImage(
    _bytes.putIfAbsent(
      file,
      () => File('$_imgDir/$file').existsSync()
          ? File('$_imgDir/$file').readAsBytesSync()
          : File('$_imgDir/war_94.jpg').readAsBytesSync(),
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
  Size size = const Size(1280, 720),
  DisplayLanguage language = DisplayLanguage.fr,
  bool menu = false,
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
        child: AppStringsScope(
          strings: AppStrings.forLanguage(language),
          child: RepaintBoundary(key: _key, child: child),
        ),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  if (menu) {
    await tester.tap(find.byKey(ForgeKeys.sidesMenu));
    await tester.pump(const Duration(milliseconds: 300));
  }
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
  Size size = const Size(390, 844),
  DisplayLanguage language = DisplayLanguage.fr,
  bool menu = false,
}) async {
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
        child: AppStringsScope(
          strings: AppStrings.forLanguage(language),
          child: RepaintBoundary(key: _key, child: child),
        ),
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
  if (state.preview!.open == null) {
    // DC11 : Valki est plus bas que le premier écran.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -560));
    await tester.pump(const Duration(milliseconds: 600));
  }
  if (menu) {
    await tester.tap(find.byKey(MobileKeys.sheetSides));
    await tester.pump(const Duration(milliseconds: 300));
  }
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

  for (final (name, state, size, menu, brightness) in [
    ('dc01-defaut-dark', _default, _wide, false, Brightness.dark),
    ('dc01c-defaut-light', _default, _wide, false, Brightness.light),
    ('dc02-menu-ouvert-dark', _default, _wide, true, Brightness.dark),
    ('dc03-avant-dark', _front, _wide, false, Brightness.dark),
    ('dc04-un-cote-dark', _oneSide, _wide, false, Brightness.dark),
    ('dc05-grille-avant-dark', _gridFront, _wide, false, Brightness.dark),
    ('dc06-grille-arriere-dark', _gridBack, _wide, false, Brightness.dark),
    ('dc07-reglage-avant-dark', _deckFront, _wide, false, Brightness.dark),
    ('dc08-grille-deux-cotes-dark', _gridBoth, _wide, false, Brightness.dark),
    ('dc12-defaut-dark', _default, _mid, false, Brightness.dark),
    ('dc13-menu-ouvert-dark', _default, _mid, true, Brightness.dark),
    ('dc14-1280-dark', _two, _wide, false, Brightness.dark),
    ('dc14-960-dark', _two, _mid, false, Brightness.dark),
    ('dc14-880-dark', _two, Size(880, 680), false, Brightness.dark),
    ('dc14-740-dark', _two, Size(740, 680), false, Brightness.dark),
    ('q4-trois-filtres-dark', _three, _mid, false, Brightness.dark),
    ('q4-trois-filtres-menu-dark', _three, _mid, true, Brightness.dark),
    ('eventail-avant-dark', _gridFan, _wide, false, Brightness.dark),
    ('eventail-avant-light', _gridFan, _wide, false, Brightness.light),
    ('eventail-dernier-dark', _gridFanLast, _wide, false, Brightness.dark),
  ]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('$tag $name', (tester) async {
      await _desktop(
        tester,
        name: '$name-$tag',
        state: state,
        size: size,
        menu: menu,
        brightness: brightness,
      );
    });
  }

  for (final (name, state, size, menu) in [
    ('en-dc02-menu-ouvert', _default, _wide, true),
    ('en-dc05-grille-avant', _gridFront, _wide, false),
    ('en-dc12-defaut', _default, _mid, false),
  ]) {
    testWidgets(name, (tester) async {
      await _desktop(
        tester,
        name: '$name-${size.width.toInt()}x${size.height.toInt()}',
        state: state,
        size: size,
        menu: menu,
        language: DisplayLanguage.en,
      );
    });
  }

  for (final (name, state, size, menu, web, language) in [
    ('dc09-telephone', _one, _phoneSize, false, false, DisplayLanguage.fr),
    ('dc10-telephone-menu', _one, _phoneSize, true, false, DisplayLanguage.fr),
    (
      'dc11-telephone-grille',
      _gridFront,
      _phoneSize,
      false,
      false,
      DisplayLanguage.fr,
    ),
    (
      'dc09-telephone-court',
      _default,
      Size(360, 640),
      false,
      false,
      DisplayLanguage.fr,
    ),
    (
      'telephone-deux-exemplaires',
      _phoneMixed,
      _phoneSize,
      false,
      false,
      DisplayLanguage.fr,
    ),
    ('dc09-web-etroit', _front, _phoneSize, false, true, DisplayLanguage.fr),
    (
      'en-dc09-telephone',
      _default,
      _phoneSize,
      false,
      false,
      DisplayLanguage.en,
    ),
  ]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('$tag $name', (tester) async {
      await _phone(
        tester,
        name: '$name-$tag',
        state: state,
        size: size,
        menu: menu,
        web: web,
        language: language,
      );
    });
  }
}

const _wide = Size(1280, 720);
const _mid = Size(960, 680);
const _phoneSize = Size(390, 844);
