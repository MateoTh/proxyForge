// FT-125 : les jetons dans la logique des exemplaires.
// Cinq jeux × sombre / clair en 1280 × 720 : section Jetons en simple face
// avec l'éventail de Treasure (3 exemplaires, deux arts) et un jeton décoché
// (H6), le panneau ouvert sur l'exemplaire 2 de Treasure, le mode
// recto-verso (paires inchangées) ; le panneau en 800 × 600 (Magic,
// sombre).
// Les images sont des images de cartes de la maquette : la capture vérifie
// le thème et la mise en page, pas le catalogue.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft125_jetons_captures_test.dart`), il écrit dans
// refs/choix-des-arts/qa/ft125/ (ou dans `--dart-define=OUT=…`).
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
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/choix-des-arts/qa/ft125',
);

const _games = [
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
];

/// Image de la maquette pour chaque vignette (pas d'image de jeton).
const _images = {
  'tafr_15.jpg': 'cmm_641.jpg',
  'tclb_2.jpg': 'mh3_275.jpg',
  'tsld_7.jpg': 'blc_184.jpg',
  'tmkc_3.jpg': 'war_204.jpg',
  'tsoc_27.jpg': 'khm_114.jpg',
  'otj_211.jpg': 'otj_211.jpg',
  '2ed_162.jpg': '2ed_162.jpg',
};

Uri _url(String set, String number) =>
    Uri.parse('https://c/normal/${set}_$number.jpg');

PreviewCard _card(String key, String name, String identity, int qty) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: _url(parts[0], parts[1]),
    identity: identity,
  );
}

PreviewToken _token(PreviewCard c, {bool on = true}) =>
    PreviewToken(card: c, kind: CardKind.token, enabled: on);

Printing _printing(String set, String number, String artist, int year) =>
    Printing(
      set: set,
      setName: 'Set ${set.toUpperCase()}',
      number: number,
      lang: 'en',
      name: 'Treasure',
      printedName: null,
      artist: artist,
      frameEffects: const [],
      releasedAt: DateTime(year),
      paper: true,
      digital: false,
      thumbnailUrl: _url(set, number),
      layout: 'token',
    );

/// Kambal ×1, Bolt ×4 ; jetons : Treasure TAFR 15 ×2 + TCLB 2 ×1 (un
/// éventail de 3), Soldier ×1, Food ×2 décoché.
ForgeState _state({bool duplex = false, CopyRef? copy}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: PreviewState(
        summary: const RunSummary(lineCount: 7, cardCount: 5),
        cards: [
          _card('otj-211', 'Kambal, Profiteering Mayor', 'O-kambal', 1),
          _card('2ed-162', 'Lightning Bolt', 'O-bolt', 4),
        ],
        tokens: [
          _token(_card('tafr-15', 'Treasure', 'O-treasure', 2)),
          _token(_card('tclb-2', 'Treasure', 'O-treasure', 1)),
          _token(_card('tmkc-3', 'Soldier', 'O-soldier', 1)),
          _token(_card('tsoc-27', 'Food', 'O-food', 2), on: false),
        ],
        tokenDuplex: duplex,
        open: copy == null ? null : const CardKey('tclb-2'),
        openCopy: copy,
        printings: copy == null ? PrintingsLoad.idle : PrintingsLoad.ready,
        catalogs: {
          'O-treasure': [
            _printing('tafr', '15', 'Kiki', 2021),
            _printing('tclb', '2', 'Lorenzo', 2022),
            _printing('tsld', '7', 'Kiki', 2023),
          ],
        },
      ),
    );

final _bytes = <String, Uint8List>{};

ImageProvider _thumb(Uri url) {
  final last = url.pathSegments.last;
  final file = _images[last] ?? last;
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

Future<void> _shoot(WidgetTester tester, String name) async {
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
    final image = await boundary.toImage(pixelRatio: 1);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _capture(
  WidgetTester tester, {
  required String name,
  required ForgeState state,
  required GameId game,
  required Brightness brightness,
  Size size = const Size(1280, 720),
  bool toTokens = true,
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
  await tester.pump(const Duration(seconds: 1));
  if (toTokens) {
    // La section Jetons en haut de la zone visible.
    await Scrollable.ensureVisible(
      tester.element(find.byKey(ForgeKeys.tokenSection)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
  await _shoot(tester, name);
  expect(tester.takeException(), isNull);
  // Laisse expirer le message de 6 s.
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

  for (final b in Brightness.values) {
    for (final game in _games) {
      for (final (tag, state) in [
        ('h6-eventail', _state()),
        ('h6-panneau', _state(copy: const CopyRef('O-treasure', 2))),
        ('recto-verso', _state(duplex: true)),
      ]) {
        testWidgets('$tag ${game.name} ${b.name}', (tester) async {
          await _capture(
            tester,
            name: '1280x720-$tag-${game.name}-${b.name}',
            state: state,
            game: game,
            brightness: b,
          );
        });
      }
    }
  }

  for (final size in const [Size(800, 600), Size(960, 680)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('$tag h6-panneau magic dark', (tester) async {
      await _capture(
        tester,
        name: '$tag-h6-panneau-magic-dark',
        state: _state(copy: const CopyRef('O-treasure', 2)),
        game: GameId.magic,
        brightness: Brightness.dark,
        size: size,
      );
    });
  }
}
