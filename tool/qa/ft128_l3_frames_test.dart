// FT-128 L3 : enregistrements du lot « caractère » (MA10, MA12, MA13, MA14),
// image par image à 60 i/s sur l'horloge des tests (durées exactes), dans la
// vraie app : `ProxyforgeApp` (son `builder:` pose `MotionScope` et
// `ThemeFade`, l'unique fondu de thème) autour de la vraie page (desktop
// 1280 × 720 avec ForgePage, téléphone 390 × 844 avec MobileForgePage sous
// iOS), départ sombre et départ clair, mouvement normal et « moins de
// mouvement ».
//
// Scénario, enchaîné : accueil vide en Magic ; changement de jeu Magic →
// Pokémon (MA10 : accent en fondu, traits effacés puis redessinés de bas en
// haut ; en réduit, couleur seule) ; changement de luminosité du système
// (MA14 : fondu des couleurs, ombres et traits) ; une decklist collée ; appui
// long puis relâchement sur « Forger » (MA12 : 0,96 puis retour ; en réduit,
// éclaircissement ; le Cubit simulé ne fait rien) ; changements d'étape
// (MA13) : Accueil → Aperçu, « Retour » (Aperçu → Accueil), Accueil →
// Aperçu, Aperçu → En cours.
//
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft128_l3_frames_test.dart`) ; il écrit les images
// dans `--dart-define=FRAMES=…` (par défaut build/ft128-frames-l3/) ; le
// script tool/qa/ft128_encode.sh en fait des MP4 :
// `sh tool/qa/ft128_encode.sh build/ft128-frames-l3 refs/micro-animations/qa/l3`.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';

import '../../test/support/forge_fakes.dart';
import '../../test/support/game_fakes.dart';
import '../../test/support/orchestrator_fakes.dart';
import '../../test/support/web_home_support.dart';

final _magic = testGame();

final _pokemon = Game(
  id: GameId.pokemon,
  sourceName: 'TCGdex',
  sourceHost: 'api.tcgdex.net',
  format: CardFormat.pokemon,
  parser: const PokemonDecklistParser(),
  resolver: FakeResolver(),
  printings: const NoPrintings(),
  cacheNamespace: 'tcgdex',
);

/// Le Cubit simulé : le jeu courant (lu par `ProxyforgeApp` pour le thème)
/// et des actions qui ne font rien ; les états viennent du scénario.
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  _MockCubit(this._onSelect);

  final void Function(GameId) _onSelect;
  Game _game = _magic;

  @override
  Game get game => _game;

  @override
  List<GameId> get games => const [GameId.magic, GameId.pokemon];

  @override
  Map<GameId, DeckParser> get parsers => {
    GameId.magic: _magic.parser,
    GameId.pokemon: _pokemon.parser,
  };

  @override
  void selectGame(GameId id) {
    _game = id == GameId.pokemon ? _pokemon : _magic;
    _onSelect(id);
  }

  @override
  void dismissGameIntro() {}

  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};

  @override
  Future<void> forge() async {}

  @override
  Future<void> openPreview({bool tokens = false}) async {}

  @override
  void closePreview() {}
}

const _imgDir = 'refs/maquette/agrandir-img';
const _frames = String.fromEnvironment(
  'FRAMES',
  defaultValue: 'build/ft128-frames-l3',
);

/// Une image par 1/60 s.
const _frame = Duration(microseconds: 16667);

const _files = [
  'otj_211', 'otj_195', '2ed_162', 'khm_114', 'war_204', 'c21_336', //
  'cmr_136', 'cmr_319', 'cmr_297', 'cmr_350', 'cmr_41', 'iko_9',
];

final _images = <String, MemoryImage>{};

/// Une seule image de repli, décodée d'avance : une carte sans fichier
/// (exemple Pokémon de la planche) ne montre pas son nom une image durant.
final _fallback = MemoryImage(
  File('$_imgDir/2ed_162.jpg').readAsBytesSync(),
);

ImageProvider _thumb(Uri url) {
  final name = url.pathSegments.last.replaceAll('-', '_');
  final file = File('$_imgDir/$name');
  if (!file.existsSync()) return _fallback;
  return _images.putIfAbsent(name, () => MemoryImage(file.readAsBytesSync()));
}

// --- États -----------------------------------------------------------------

ForgeState _base(bool phone, GameId game) => ForgeState(
  settings: phone
      ? ForgeSettings(
          outputDir: '/docs',
          skipUpscale: true,
          game: game,
          gameIntroSeen: true,
        )
      : ForgeSettings(
          outputDir: '/out',
          model: 'upscayl-standard-4x',
          game: game,
          gameIntroSeen: true,
        ),
  engine: readyEngine,
  cache: sampleCache,
);

final _deck = GameCopy.pokemon.exampleDecklist;

ForgeState _home(bool phone, GameId game, {bool deck = false}) =>
    _base(phone, game).copyWith(
      input: deck ? PastedDecklist(_deck) : const NoDecklist(),
    );

PreviewCard _card(String set, String number, String name, {int qty = 1}) =>
    PreviewCard(
      key: CardKey('$set-$number'),
      originalKey: CardKey('$set-$number'),
      name: name,
      set: set,
      number: number,
      qty: qty,
      dfc: false,
      thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
      identity: 'O-$set$number',
    );

final _cards = [
  _card('otj', '211', 'Kambal, Profiteering Mayor'),
  _card('otj', '195', 'Baron Bertram Graywater'),
  _card('2ed', '162', 'Lightning Bolt', qty: 4),
  _card('khm', '114', 'Valki, God of Lies'),
  _card('cmr', '319', 'Jeweled Lotus'),
  _card('c21', '336', 'Sol Ring'),
];

ForgeState _preview(bool phone) =>
    _home(phone, GameId.pokemon, deck: true).copyWith(
      phase: ForgePhase.preview,
      preview: PreviewState(
        summary: const RunSummary(lineCount: 6, cardCount: 9),
        cards: _cards,
      ),
    );

StepProgress _step(ForgeStep step, StepStatus status, [String detail = '']) =>
    StepProgress(step: step, status: status, detail: detail);

ForgeState _running(bool phone) =>
    _home(phone, GameId.pokemon, deck: true).copyWith(
      phase: ForgePhase.running,
      summary: const RunSummary(lineCount: 6, cardCount: 9),
      steps: [
        _step(ForgeStep.parse, StepStatus.done, '6 lignes, 9 cartes'),
        _step(ForgeStep.resolve, StepStatus.done),
        _step(ForgeStep.download, StepStatus.active),
        if (!phone) _step(ForgeStep.upscale, StepStatus.todo),
        _step(ForgeStep.pdf, StepStatus.todo),
      ],
      run: RunProgress(
        images: [
          for (var i = 0; i < 9; i++)
            RunImage(
              name: 'Carte ${i + 1}',
              path: i < 3 ? '/cache/${_files[i]}.jpg' : null,
            ),
        ],
        done: 3,
        total: 9,
        fraction: 3 / 9,
        found: 9,
        imageCount: 9,
      ),
    );

// --- Scénario --------------------------------------------------------------

enum _Act { none, game, brightness, state, press, release, back }

/// Les étapes : (nom, geste, état éventuel, durée filmée).
List<(String, _Act, ForgeState?, Duration)> _script(bool phone) {
  Duration ms(int v) => Duration(milliseconds: v);
  return [
    ('repos', _Act.none, null, ms(300)),
    // MA10 : 400 ms (250 en fondu de l'accent), + pause.
    ('jeu', _Act.game, null, ms(700)),
    // MA14 : 200 ms (100 en réduit), + pause.
    ('luminosite', _Act.brightness, null, ms(500)),
    // Decklist collée (MA7 du lot L2 s'y joue) : le bouton devient actif.
    ('collage', _Act.state, _home(phone, GameId.pokemon, deck: true), ms(1300)),
    // MA12 : appui tenu (80 ms d'aller), relâchement (200 ms de retour).
    ('appui', _Act.press, null, ms(400)),
    ('relache', _Act.release, null, ms(500)),
    // MA13 : 300 ms (sortie 200, entrée 200 décalée de 100), + pause.
    ('apercu', _Act.state, _preview(phone), ms(700)),
    ('retour', _Act.back, _home(phone, GameId.pokemon, deck: true), ms(700)),
    ('apercu-2', _Act.state, _preview(phone), ms(700)),
    ('en-cours', _Act.state, _running(phone), ms(800)),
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
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  if (reduced) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final script = _script(phone);
  final states = StreamController<ForgeState>();
  addTearDown(states.close);
  var current = _home(phone, GameId.magic);
  final cubit = _MockCubit((id) {
    current = current.copyWith(
      settings: current.settings.copyWith(game: id),
    );
    states.add(current);
  });
  whenListen(cubit, states.stream, initialState: current);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ProxyforgeApp(
        cubit: cubit,
        home: phone
            ? MobileForgePage(
                thumbnailImage: _thumb,
                isWeb: false,
                onHome: () {},
              )
            : ForgePage(thumbnailImage: _thumb, isWeb: false),
      ),
    ),
  );
  // Toutes les images décodées avant de filmer.
  final context = tester.element(find.byType(MaterialApp));
  for (final f in _files) {
    _thumb(Uri.parse('https://c/normal/$f.jpg'));
  }
  for (final c in _cards) {
    _thumb(c.thumbnailUrl!);
  }
  await tester.runAsync(() async {
    for (final image in [..._images.values, _fallback]) {
      await precacheImage(image, context);
    }
  });
  await tester.pump(const Duration(milliseconds: 500));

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

  TestGesture? gesture;
  for (final (_, act, state, length) in script) {
    switch (act) {
      case _Act.none || _Act.state:
        break;
      case _Act.game:
        cubit.selectGame(GameId.pokemon);
      case _Act.brightness:
        tester.platformDispatcher.platformBrightnessTestValue =
            brightness == Brightness.dark ? Brightness.light : Brightness.dark;
      case _Act.press:
        final button = find.byKey(
          phone ? MobileKeys.forgeButton : ForgeKeys.forgeButton,
        );
        // Le bouton doit être à l'écran sans défiler (pas de saut filmé).
        expect(
          (Offset.zero & size).contains(tester.getCenter(button)),
          isTrue,
          reason: 'Forger hors de l\'écran',
        );
        gesture = await tester.startGesture(
          tester.getCenter(button),
          kind: phone ? PointerDeviceKind.touch : PointerDeviceKind.mouse,
        );
      case _Act.release:
        await gesture!.up();
        if (!phone) await gesture.removePointer();
      case _Act.back:
        await tester.tap(
          find.byKey(phone ? MobileKeys.backButton : ForgeKeys.previewBack),
        );
    }
    if (state != null) {
      current = state;
      states.add(state);
    }
    // Le Cubit livre l'état (micro-tâche).
    await tester.pump(Duration.zero);
    await film(length);
  }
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
        testWidgets('L3 $name', timeout: const Timeout(Duration(minutes: 20)), (
          tester,
        ) async {
          debugDefaultTargetPlatformOverride = phone
              ? TargetPlatform.iOS
              : TargetPlatform.macOS;
          try {
            await _record(
              tester,
              name: name,
              phone: phone,
              brightness: b,
              reduced: reduced,
            );
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }
    }
  }
}
