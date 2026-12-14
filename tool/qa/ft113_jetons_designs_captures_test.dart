// FT-113 : captures des designs perso des jetons dans l'Aperçu desktop
// (bande d'un jeton, tuiles Perso / Image manquante, paire, barre), sombre
// et clair, en 960 × 680 comme la maquette. Hors suite : lancé à la main
// (`flutter test tool/qa/ft113_jetons_designs_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/maquette/qa/ft113/ (ou dans OUT).
import 'dart:convert';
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
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../test/support/fixtures.dart';
import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(960, 680);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft113',
);

/// La grille de A1 : (nom, édition, numéro, quantité, double face).
const _deck = [
  ('Kambal, Profiteering Mayor', 'otj', '211', 1, false),
  ('Baron Bertram Graywater', 'otj', '195', 1, false),
  ('Lightning Bolt', '2ed', '162', 4, false),
  ('Valki, God of Lies', 'khm', '114', 1, true),
  ('Adrix and Nev, Twincasters', 'c21', '336', 2, false),
  ("Nadier’s Nightblade", 'cmm', '641', 1, false),
  ('Jeweled Lotus', 'cmr', '319', 1, false),
  ('Arcane Signet', 'cmr', '297', 1, false),
  ('Command Tower', 'cmr', '350', 1, false),
  ('Hunted Horror', 'clb', '758', 1, false),
  ('Raise the Alarm', 'cmr', '41', 1, false),
  ('Blood Artist', 'avr', '86', 1, false),
  ('Zulaport Cutthroat', 'bfz', '126', 1, false),
  ('Vito, Thorn of the Dusk Rose', 'm21', '127', 1, false),
  ('Divine Arrow', 'iko', '9', 1, false),
  ('Mayhem Devil', 'war', '204', 1, false),
  ('Judith, the Scourge Diva', 'rna', '185', 1, false),
  ('Kaya’s Ghostform', 'war', '94', 1, false),
];

final _nadier = [
  for (final c
      in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
    ScryfallPrinting.fromJson((c as Map).cast<String, Object?>())!,
];

/// Vignette d'impression Scryfall → image locale de la maquette.
final _byUrl = {
  for (final p in _nadier) ...{
    ?p.thumbnailUrl?.pathSegments.last: _local(p),
    for (final f in p.faces) f.imageUrl.pathSegments.last: _local(p),
  },
};

String _local(Printing p) =>
    '${p.set}_${p.number}'.toLowerCase().replaceAll('-', '_');

List<PreviewCard> _cards() => [
  for (final (name, set, number, qty, dfc) in _deck)
    PreviewCard(
      key: CardKey('$set-$number'),
      // Nadier a changé d'impression (point « modifiée »).
      originalKey: CardKey(set == 'cmm' ? 'cmr-136' : '$set-$number'),
      name: name,
      set: set,
      number: number,
      qty: qty,
      dfc: dfc,
      thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
      identity: set == 'cmm' ? 'O-nadier' : 'O-$set$number',
    ),
];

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
          summary: const RunSummary(lineCount: 20, cardCount: 22),
          cards: _cards(),
        ),
      ),
    );

final _gold = Design(
  id: 't1',
  name: 'Or',
  identity: 'O-tafr-15',
  cardName: 'Treasure',
  createdAt: DateTime(2026, 12, 10),
  frontPath: '$_imgDir/war_204.jpg',
  size: const ImageSize(744, 1039),
);
final _alter = Design(
  id: 'd1',
  name: 'Bolt alter',
  identity: 'O-2ed162',
  cardName: 'Lightning Bolt',
  createdAt: DateTime(2026, 12, 9),
  frontPath: '$_imgDir/2ed_162.jpg',
  size: const ImageSize(1200, 900),
);
final _library = DesignLibrary([_gold, _alter]);

PreviewCard _tokenCard(String key, String name, {String? missing}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: 2,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/tok/${parts[0]}_${parts[1]}.jpg'),
    identity: 'O-$key',
    missingDesign: missing,
  );
}

PreviewToken _token(PreviewCard card) =>
    PreviewToken(card: card, kind: CardKind.token, enabled: true);

Printing _tokenPrinting(String set, String number, int year) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Treasure',
  printedName: null,
  artist: 'Artiste',
  frameEffects: const [],
  releasedAt: DateTime(year),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/tok/${set}_$number.jpg'),
  layout: 'token',
);

final _catalog = {
  'O-tafr-15': [
    _tokenPrinting('tafr', '15', 2021),
    _tokenPrinting('tclb', '2', 2022),
    _tokenPrinting('totj', '22', 2024),
  ],
};

final _treasure = _tokenCard('tafr-15', 'Treasure');
final _treasureGold = _tokenCard('tafr-15', 'Treasure').withDesign(_gold);
final _soldierMissing = _tokenCard('tmkc-3', 'Soldier', missing: 'Garde');

// T1 : la bande d'un jeton ouvert (Importer, son design, Scryfall).
final _t1 = _state(
  (p) => p.copyWith(
    designs: _library,
    tokens: [_token(_treasure), _token(_tokenCard('tmkc-3', 'Soldier'))],
    tokenDuplex: false,
    open: const CardKey('tafr-15'),
    printings: PrintingsLoad.ready,
    catalogs: _catalog,
  ),
);
// T2 : un jeton à design ouvert (« Revenir à Scryfall »).
final _t2 = _state(
  (p) => p.copyWith(
    designs: _library,
    tokens: [_token(_treasureGold), _token(_tokenCard('tmkc-3', 'Soldier'))],
    tokenDuplex: false,
    open: _treasureGold.key,
    printings: PrintingsLoad.ready,
    catalogs: _catalog,
  ),
);
// T3 : tuiles simple face, Perso et image manquante, barre.
final _t3 = _state(
  (p) => p.copyWith(
    designs: _library,
    tokens: [_token(_treasureGold), _token(_soldierMissing)],
    tokenDuplex: false,
  ),
);
// T4 : une paire, une face perso, une face à image manquante.
final _t4 = _state(
  (p) => p.copyWith(
    designs: _library,
    tokens: [_token(_treasureGold), _token(_soldierMissing)],
    tokenDuplex: true,
    tokenPins: {_treasureGold.key: _soldierMissing.key},
  ),
);

// T5 (AC-9) : compteur d'un jeton de trois exemplaires, réglé à 2.
final _t5 = _state(
  (p) => p.copyWith(
    designs: _library,
    tokens: [
      _token(_treasure.withQty(3)),
      _token(_tokenCard('tmkc-3', 'Soldier')),
    ],
    tokenDuplex: false,
    open: const CardKey('tafr-15'),
    printings: PrintingsLoad.ready,
    catalogs: _catalog,
    // FT-126 : plus de compteur (applyCount retiré).
  ),
);
// T6 (AC-9) : le jeton réparti, deux tuiles.
final _t6 = _state(
  (p) => p.copyWith(
    designs: _library,
    tokens: [
      _token(_treasureGold),
      _token(_treasure.withQty(1)),
      _token(_tokenCard('tmkc-3', 'Soldier')),
    ],
    tokenDuplex: false,
  ),
);

final _bytes = <String, Uint8List>{};

/// PNG 1 × 1 transparent : la tuile garde son aplat `sf2`.
final _clear = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

ImageProvider _thumb(Uri url) {
  if (url.pathSegments.contains('tok')) return MemoryImage(_clear);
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
    for (final (name, state, scroll) in [
      ('t1-bande-jeton', _t1, true),
      ('t2-jeton-perso-ouvert', _t2, true),
      ('t3-tuiles', _t3, true),
      ('t4-paire', _t4, true),
      ('t5-compteur-jeton', _t5, true),
      ('t6-jeton-reparti', _t6, true),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<ForgeState>.empty(),
          initialState: state,
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.macOS),
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
            home: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
            ),
          ),
        );
        if (scroll) {
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            const Offset(0, -3000),
          );
          await tester.pump();
        }
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
