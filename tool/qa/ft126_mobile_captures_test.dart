// FT-126 : le choix des arts sur téléphone (maquette refs/choix-des-arts,
// JA à JF2). Cinq jeux × sombre / clair en 390 × 844 : la grille (JA), un
// exemplaire ouvert (JB), Déjà appliqués à trois arts (JE), un filtre (JF),
// les jetons en éventail ; la feuille en 360 × 640 (Magic, sombre).
// Les images sont celles de la maquette : la capture vérifie le thème et la
// mise en page, pas le catalogue.
// Hors suite : lancé à la main
// (`flutter test tool/qa/ft126_mobile_captures_test.dart`), il écrit dans
// refs/choix-des-arts/qa/ft126/ (ou dans `--dart-define=OUT=…`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';

import '../../test/support/fixtures.dart';
import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/choix-des-arts/qa/ft126',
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
  ("Nadier’s Nightblade", 'cmm', '641', 4, false, 'O-nadier'),
  ("Nadier’s Nightblade", 'mh3', '275', 3, false, 'O-nadier'),
  ("Nadier’s Nightblade", 'cmr', '136', 4, false, 'O-nadier'),
  ('Lightning Bolt', '2ed', '162', 4, false, 'O-bolt'),
  ('Baron Bertram Graywater', 'otj', '195', 1, false, 'O-baron'),
  ('Valki, God of Lies', 'khm', '114', 2, true, 'O-valki'),
  ('Jeweled Lotus', 'cmr', '319', 1, false, 'O-lotus'),
  ('Arcane Signet', 'cmr', '297', 1, false, 'O-signet'),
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
  // Jetons : des images de la maquette.
  'tafr_15.jpg': 'war_204',
  'tclb_2.jpg': 'clb_758',
  'tmkc_3.jpg': 'iko_9',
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

PreviewToken _token(String key, String name, int qty, String identity) {
  final parts = key.split('-');
  return PreviewToken(
    card: _card((name, parts[0], parts[1], qty, false, identity)),
    kind: CardKind.token,
    enabled: true,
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
          summary: const RunSummary(lineCount: 9, cardCount: 21),
          cards: [for (final e in _deck) _card(e)],
          catalogs: {'O-nadier': _nadier},
          tokens: [
            _token('tafr-15', 'Treasure', 2, 'O-treasure'),
            _token('tclb-2', 'Treasure', 1, 'O-treasure'),
            _token('tmkc-3', 'Soldier', 1, 'O-soldier'),
          ],
          tokenDuplex: false,
        ),
      ),
    );

/// L'exemplaire 8 de Nadier (CMR 136) ouvert.
PreviewState _open(PreviewState p) => p.copyWith(
  open: const CardKey('cmr-136'),
  openCopy: const CopyRef('O-nadier', 7),
  printings: PrintingsLoad.ready,
);

final _ja = _state((p) => p);
final _jb = _state(_open);
final _jf = _state(
  (p) => _open(p).copyWith(filters: ArtFilters(artist: _nadier.first.artist)),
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
    final image = await boundary.toImage(pixelRatio: 2);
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
  Size size = const Size(390, 844),
  Future<void> Function(WidgetTester)? before,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: forgeTheme(
        brightness,
        game: game,
      ).copyWith(platform: TargetPlatform.iOS),
      builder: (context, child) => GameScope(
        game: game,
        games: _games,
        onSelect: (_) {},
        child: RepaintBoundary(key: _key, child: child),
      ),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: _thumb,
          isWeb: false,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  if (before != null) await before(tester);
  await _shoot(tester, name);
  expect(tester.takeException(), isNull);
}

Future<void> _toTokens(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(MobileKeys.tokenSection),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _toApplied(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(MobileKeys.sheetApplied(0)),
    120,
    scrollable: find
        .descendant(
          of: find.byKey(MobileKeys.sheetBody),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump(const Duration(milliseconds: 300));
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
      for (final (tag, state, before)
          in <(String, ForgeState, Future<void> Function(WidgetTester)?)>[
            ('ja-grille', _ja, null),
            ('jb-exemplaire', _jb, null),
            ('je-deja-appliques', _jb, _toApplied),
            ('jf-filtre', _jf, null),
            ('jetons', _ja, _toTokens),
          ]) {
        testWidgets('$tag ${game.name} ${b.name}', (tester) async {
          await _capture(
            tester,
            name: '390x844-$tag-${game.name}-${b.name}',
            state: state,
            game: game,
            brightness: b,
            before: before,
          );
        });
      }
    }
  }

  testWidgets('360x640 jb-exemplaire magic dark', (tester) async {
    await _capture(
      tester,
      name: '360x640-jb-exemplaire-magic-dark',
      state: _jb,
      game: GameId.magic,
      brightness: Brightness.dark,
      size: const Size(360, 640),
    );
  });
}
