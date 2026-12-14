// FT-124 : les filtres des impressions.
// Cinq jeux × sombre / clair en 1280 × 720 : filtres au repos (F1), liste
// des extensions ouverte (F2), filtres combinés (F5), aucun résultat (F6) ;
// la liste des artistes avec recherche (F3, Magic) ; F1 et F5 en 960 × 680
// et 800 × 600 (Magic, sombre, vignettes 100 × 140).
// Le catalogue est celui de Nadier's Nightblade, adapté à la donnée de
// chaque jeu : Pokémon et Riftbound sans pleine illustration, Lorcana avec
// une « Enchantée », Yu-Gi-Oh! sans extension nommée ni artiste.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft124_filtres_captures_test.dart`), il écrit
// dans refs/choix-des-arts/qa/ft124/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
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
  defaultValue: 'refs/choix-des-arts/qa/ft124',
);

const _games = [
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
];

/// (nom, édition, numéro, quantité, double face, identité).
const _deck = [
  ('Kambal, Profiteering Mayor', 'otj', '211', 1, false, 'O-kambal'),
  ("Nadier’s Nightblade", 'cmm', '641', 3, false, 'O-nadier'),
  ("Nadier’s Nightblade", 'mh3', '275', 2, false, 'O-nadier'),
  ("Nadier’s Nightblade", 'cmr', '136', 1, false, 'O-nadier'),
  ('Lightning Bolt', '2ed', '162', 4, false, 'O-bolt'),
  ('Valki, God of Lies', 'khm', '114', 1, true, 'O-valki'),
  ('Adrix and Nev, Twincasters', 'c21', '336', 2, false, 'O-adrix'),
  ('Jeweled Lotus', 'cmr', '319', 1, false, 'O-lotus'),
  ('Arcane Signet', 'cmr', '297', 1, false, 'O-signet'),
  ('Command Tower', 'cmr', '350', 1, false, 'O-tower'),
  ('Hunted Horror', 'clb', '758', 1, false, 'O-horror'),
  ('Blood Artist', 'avr', '86', 1, false, 'O-artist'),
  ('Mayhem Devil', 'war', '204', 1, false, 'O-devil'),
];

final _nadier = [
  for (final c
      in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

final _byUrl = {
  for (final p in _nadier) ...{
    ?p.thumbnailUrl?.pathSegments.last: _local(p),
    for (final f in p.faces) f.imageUrl.pathSegments.last: _local(p),
  },
};

String _local(Printing p) =>
    '${p.set}_${p.number}'.toLowerCase().replaceAll('-', '_');

PreviewCard _card((String, String, String, int, bool, String) e) {
  final (name, set, number, qty, dfc, identity) = e;
  return PreviewCard(
    key: CardKey('$set-$number'),
    originalKey: CardKey(identity == 'O-nadier' ? 'cmm-641' : '$set-$number'),
    name: name,
    set: set,
    number: number,
    qty: qty,
    dfc: dfc,
    thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
    identity: identity,
  );
}

/// [p] avec la donnée d'un autre jeu.
Printing _as(
  Printing p, {
  String? setName,
  String? artist,
  bool keepArtist = true,
  bool fullArt = false,
  String? borderColor,
  List<String> frameEffects = const [],
}) => Printing(
  set: p.set,
  setName: setName ?? p.setName,
  number: p.number,
  lang: p.lang,
  name: p.name,
  printedName: p.printedName,
  artist: keepArtist ? (artist ?? p.artist) : null,
  frameEffects: frameEffects,
  releasedAt: p.releasedAt,
  paper: p.paper,
  digital: p.digital,
  thumbnailUrl: p.thumbnailUrl,
  layout: p.layout,
  backThumbnailUrl: p.backThumbnailUrl,
  borderColor: borderColor,
  promo: p.promo,
  illustration: p.illustration,
  lowRes: p.lowRes,
  faces: p.faces,
  details: p.details,
  fullArt: fullArt,
);

List<Printing> _catalogFor(GameId game) => switch (game) {
  GameId.magic => _nadier,
  // Lorcana : l'impression sans bordure devient « Enchantée ».
  GameId.lorcana => [
    for (final p in _nadier)
      _as(p, frameEffects: [if (p.borderColor == 'borderless') 'enchanted']),
  ],
  // Yu-Gi-Oh! : des artworks sans extension nommée ni artiste.
  GameId.yugioh => [
    for (final p in _nadier) _as(p, setName: '', keepArtist: false),
  ],
  _ => [for (final p in _nadier) _as(p, borderColor: 'black')],
};

/// F3 : douze artistes de plus (la liste a sa recherche).
const _moreArtists = [
  'Adam Paquette',
  'Carlos Palma Cruchaga',
  'Dan Mumford',
  'Josu Hernaiz',
  'Julian Kok Joon Wen',
  'Marco Gorlei',
  'Piotr Dura',
  'Salvatorre Zee Yazzie',
  'Sergey Glushakov',
  'Alayna Danner',
];

final _wide = [
  ..._nadier,
  for (final (i, a) in _moreArtists.indexed)
    _as(
      _nadier.last,
      artist: a,
      borderColor: 'black',
    ).withKey('sld', '${900 + i}', 'Secret Lair Drop'),
];

extension on Printing {
  Printing withKey(String set, String number, String setName) => Printing(
    set: set,
    setName: setName,
    number: number,
    lang: lang,
    name: name,
    printedName: printedName,
    artist: artist,
    frameEffects: frameEffects,
    releasedAt: DateTime(2025, 1, 1),
    paper: true,
    digital: false,
    thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
    layout: layout,
  );
}

/// L'exemplaire 2 de Nadier ouvert (comme FT-123 B), avec [filters].
ForgeState _open(
  GameId game, {
  ArtFilters filters = ArtFilters.none,
  List<Printing>? catalog,
}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: PreviewState(
        summary: const RunSummary(lineCount: 13, cardCount: 20),
        cards: [for (final e in _deck) _card(e)],
        catalogs: {'O-nadier': catalog ?? _catalogFor(game)},
        open: const CardKey('cmm-641'),
        openCopy: const CopyRef('O-nadier', 1),
        printings: PrintingsLoad.ready,
        filters: filters,
      ),
    );

/// F5 : trois filtres (deux sans pleine illustration) → CMM 641.
ArtFilters _f5(GameId game) => ArtFilters(
  fullArt: game == GameId.magic || game == GameId.lorcana,
  set: 'cmm',
  artist: 'Douglas Shuler',
);

/// F6 : aucune impression de MH3 par Douglas Shuler.
const _f6 = ArtFilters(set: 'mh3', artist: 'Douglas Shuler');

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
  Key? tap,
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
  if (tap != null) {
    await tester.tap(find.byKey(tap));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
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
      final filtering = game != GameId.yugioh;
      for (final (tag, state, tap) in [
        ('f1-repos', _open(game), null),
        if (filtering) ('f2-extensions', _open(game), ForgeKeys.filterSet),
        if (filtering) ('f5-combines', _open(game, filters: _f5(game)), null),
        if (filtering) ('f6-vide', _open(game, filters: _f6), null),
      ]) {
        testWidgets('$tag ${game.name} ${b.name}', (tester) async {
          await _capture(
            tester,
            name: '1280x720-$tag-${game.name}-${b.name}',
            state: state,
            game: game,
            brightness: b,
            tap: tap,
          );
        });
      }
    }
    testWidgets('f3-artistes-recherche magic ${b.name}', (tester) async {
      await _capture(
        tester,
        name: '1280x720-f3-artistes-recherche-magic-${b.name}',
        state: _open(GameId.magic, catalog: _wide),
        game: GameId.magic,
        brightness: b,
        tap: ForgeKeys.filterArtist,
      );
    });
  }

  for (final size in const [Size(800, 600), Size(960, 680)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    for (final (name, state) in [
      ('f1-repos', _open(GameId.magic)),
      ('f5-combines', _open(GameId.magic, filters: _f5(GameId.magic))),
    ]) {
      testWidgets('$tag $name magic dark', (tester) async {
        await _capture(
          tester,
          name: '$tag-$name-magic-dark',
          state: state,
          game: GameId.magic,
          brightness: Brightness.dark,
          size: size,
        );
      });
    }
  }
}
