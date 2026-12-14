// FT-123 : le panneau du bas en catégories.
// Cinq jeux × sombre / clair en 1280 × 720 : exemplaire ouvert avec « Déjà
// appliqués » (B / E2), deux catégories repliées (R2), chargement (G1),
// impressions indisponibles (H5), designs perso (H3) ; plus B en 800 × 600
// et 960 × 680 (Magic, sombre).
// Les images sont celles de la maquette (Magic) quel que soit le jeu : la
// capture vérifie le thème et la mise en page, pas le catalogue.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft123_categories_captures_test.dart`), il écrit
// dans refs/choix-des-arts/qa/ft123/ (ou dans `--dart-define=OUT=…`).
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
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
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
  defaultValue: 'refs/choix-des-arts/qa/ft123',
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

ForgeState _state(PreviewState Function(PreviewState) edit) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: edit(
        PreviewState(
          summary: const RunSummary(lineCount: 13, cardCount: 20),
          cards: [for (final e in _deck) _card(e)],
          catalogs: {'O-nadier': _nadier},
        ),
      ),
    );

/// B / E2 : l'exemplaire 2 de Nadier ouvert ; « Déjà appliqués » : 2 × MH3
/// 275 et 1 × CMR 136.
final _b = _state(
  (p) => p.copyWith(
    open: const CardKey('cmm-641'),
    openCopy: const CopyRef('O-nadier', 1),
    printings: PrintingsLoad.ready,
  ),
);

/// R2 : « Déjà appliqués » et « Impressions » repliées.
final _r2 = _b.copyWith(
  collapsed: {ArtCategory.applied, ArtCategory.printings},
);

/// G1 : impressions en cours de chargement.
final _g1 = _b.copyWith(
  preview: _b.preview!.copyWith(
    printings: PrintingsLoad.loading,
    catalogs: const {},
  ),
);

/// H5 : impressions indisponibles.
final _h5 = _b.copyWith(
  preview: _b.preview!.copyWith(
    printings: PrintingsLoad.failed,
    catalogs: const {},
  ),
);

final _alter = Design(
  id: 'a1',
  name: 'Bolt alter',
  identity: 'O-bolt',
  cardName: 'Lightning Bolt',
  createdAt: DateTime.utc(2026, 11, 1),
  frontPath: '$_imgDir/sta_42.jpg',
  size: const ImageSize(644, 900),
);

/// H3 : Lightning Bolt, 3 × 2ED 162 et 1 × design perso ; exemplaire 1
/// ouvert.
final _h3 = _state(
  (p) => p.copyWith(
    cards: [
      for (final e in _deck)
        if (e.$6 != 'O-bolt')
          _card(e)
        else ...[
          _card((e.$1, e.$2, e.$3, 3, e.$5, e.$6)),
          _card((e.$1, e.$2, e.$3, 1, e.$5, e.$6)).withDesign(_alter),
        ],
    ],
    open: const CardKey('2ed-162'),
    openCopy: const CopyRef('O-bolt', 0),
    printings: PrintingsLoad.ready,
    designs: DesignLibrary([_alter]),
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
        ('b-deja-appliques', _b),
        ('r2-repliees', _r2),
        ('g1-chargement', _g1),
        ('h5-indisponibles', _h5),
        ('h3-designs', _h3),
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
    testWidgets('$tag b-deja-appliques magic dark', (tester) async {
      await _capture(
        tester,
        name: '$tag-b-deja-appliques-magic-dark',
        state: _b,
        game: GameId.magic,
        brightness: Brightness.dark,
        size: size,
      );
    });
  }
}
