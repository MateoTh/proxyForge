// FT-099 : captures des designs perso (M1, M2, M3, M4, M5) et des jetons
// (J1 à J5) de l'Aperçu desktop, sombre et clair, rendues par le moteur
// Flutter avec les polices embarquées, en 960 × 680 comme la maquette. Hors
// suite : lancé à la main
// (`flutter test tool/qa/ft099_designs_jetons_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/maquette/qa/ft099/ (ou dans OUT).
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
import 'package:proxyforge/features/forge/domain/crop_frame.dart';
import 'package:proxyforge/features/forge/domain/design_library.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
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
  defaultValue: 'refs/maquette/qa/ft099',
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

PreviewToken _token(String key, String name, {int qty = 1, bool on = true}) {
  final parts = key.split('-');
  return PreviewToken(
    card: PreviewCard(
      key: CardKey(key),
      originalKey: CardKey(key),
      name: name,
      set: parts[0],
      number: parts[1],
      qty: qty,
      dfc: false,
      // Jetons sans image (la maquette les dessine en aplat `sf2`).
      thumbnailUrl: Uri.parse('https://c/tok/${parts[0]}_${parts[1]}.jpg'),
      identity: 'O-$key',
    ),
    kind: CardKind.token,
    enabled: on,
  );
}

final _tokens = [_token('tafr-15', 'Treasure'), _token('tmkc-3', 'Soldier')];

final _j1 = _state((p) => p.copyWith(tokens: _tokens, tokenDuplex: false));
final _j2 = _state(
  (p) => p.copyWith(
    tokens: [
      _token('tafr-15', 'Treasure', qty: 3),
      _token('tmkc-3', 'Soldier', on: false),
    ],
    tokenDuplex: false,
  ),
);
// J2, suite : le panneau des impressions d'un jeton ouvert.
final _j2b = _state(
  (p) => p.copyWith(
    tokens: [
      _token('tafr-15', 'Treasure', qty: 3),
      _token('tmkc-3', 'Soldier', on: false),
    ],
    tokenDuplex: false,
    open: const CardKey('tafr-15'),
    printings: PrintingsLoad.loading,
  ),
);
final _j3 = _state((p) => p.copyWith(tokensLoading: true));
final _j4 = _state(
  (p) => p.copyWith(
    tokens: _tokens,
    tokenPins: {const CardKey('tafr-15'): const CardKey('tmkc-3')},
  ),
);
final _j5 = _state(
  (p) => p.copyWith(
    tokens: _tokens,
    tokenPins: {const CardKey('tafr-15'): const CardKey('tmkc-3')},
    backPicker: const CardKey('tafr-15'),
  ),
);

Design _design(String id, String name, int w, int h) => Design(
  id: id,
  name: name,
  identity: 'O-2ed162',
  cardName: 'Lightning Bolt',
  createdAt: DateTime(2026, 12, 9),
  frontPath: '$_imgDir/2ed_162.jpg',
  size: ImageSize(w, h),
);

final _library = DesignLibrary([
  _design('d1', 'Bolt alter', 1200, 900),
  _design('d2', 'Bolt foil-look', 1500, 2100),
]);

Printing _boltPrinting(String set, String number, int year) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Lightning Bolt',
  printedName: null,
  artist: 'Christopher Rush',
  frameEffects: const [],
  releasedAt: DateTime(year),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
  layout: 'normal',
);

final _m1 = _state(
  (p) => p.copyWith(
    designs: _library,
    open: const CardKey('2ed-162'),
    printings: PrintingsLoad.ready,
    catalogs: {
      'O-2ed162': [
        _boltPrinting('2ed', '162', 1993),
        _boltPrinting('sta', '42', 2021),
        _boltPrinting('2x2', '117', 2022),
        _boltPrinting('m11', '149', 2010),
      ],
    },
  ),
);
final _m4 = _state(
  (p) => p.copyWith(
    designs: _library,
    cards: [
      for (final c in p.cards)
        c.set == '2ed' ? c.withDesign(_library.designs.first) : c,
    ],
  ),
);
final _m5 = _state(
  (p) => p.copyWith(
    cards: [
      for (final c in p.cards)
        c.set == '2ed'
            ? PreviewCard(
                key: c.key,
                originalKey: c.originalKey,
                name: c.name,
                set: c.set,
                number: c.number,
                qty: c.qty,
                dfc: false,
                thumbnailUrl: c.thumbnailUrl,
                identity: c.identity,
                missingDesign: 'Bolt alter',
              )
            : c,
    ],
  ),
);
final _m2 = _state(
  (p) => p.copyWith(
    designs: _library,
    open: const CardKey('2ed-162'),
    crop: CropSession(
      sourcePath: '$_imgDir/2ed_162.jpg',
      frame: CropFrame.initial(const ImageSize(1200, 900)),
      cardName: 'Lightning Bolt',
      code: '2ED 162',
      suggestedName: 'Bolt alter',
      applyTo: 4,
    ),
  ),
);
final _m3 = _state((p) => p.copyWith(designs: _library));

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
    for (final (name, state) in [
      ('j1-jetons', _j1),
      ('j2-jetons-quantite', _j2),
      ('j2b-jetons-impressions', _j2b),
      ('j3-detection', _j3),
      ('j4-recto-verso', _j4),
      ('j5-dos', _j5),
      ('m1-bande', _m1),
      ('m2-cadrage', _m2),
      ('m3-mes-designs', _m3),
      ('m4-grille', _m4),
      ('m5-manquante', _m5),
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
            // Le dialogue Mes designs (M3) est dans le Navigator : la capture
            // prend toute l'app.
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
            home: BlocProvider<ForgeCubit>.value(
              value: cubit,
              child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
            ),
          ),
        );
        if (name.startsWith('j')) {
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            const Offset(0, -3000),
          );
          await tester.pump();
        }
        if (name.startsWith('m3')) {
          await tester.tap(find.byKey(ForgeKeys.designsButton));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
