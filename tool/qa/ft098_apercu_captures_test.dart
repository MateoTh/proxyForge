// FT-098 AC-10 : captures de l'Aperçu desktop (A1 grille, A2 panneau des
// impressions, A3 vue grande carte), sombre et clair, rendues par le moteur
// Flutter avec les polices embarquées, en 960 × 680 comme la maquette. Hors
// suite : lancé à la main
// (`flutter test tool/qa/ft098_apercu_captures_test.dart [--dart-define=OUT=…]`),
// il écrit dans refs/maquette/qa/ft098/ (ou dans OUT).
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
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/print_languages.dart';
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
  defaultValue: 'refs/maquette/qa/ft098',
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

final _a1 = _state((p) => p);
final _a2 = _state(
  (p) => p.copyWith(
    open: const CardKey('cmm-641'),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
  ),
);
final _a3 = _state(
  (p) => p.copyWith(
    open: const CardKey('cmm-641'),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
    zoom: ZoomSession(
      mode: ZoomMode.printings,
      card: const CardKey('cmm-641'),
      variant: CardKey(_nadier.firstWhere((v) => v.set == 'mh3').key.value),
    ),
  ),
);

/// P2 : Lightning Bolt réparti, 2 × 2ED 162 et 2 × STA 42.
final _p2 = _state(
  (p) => p.copyWith(
    cards: [
      for (final c in _cards())
        if (c.set == '2ed') ...[
          PreviewCard(
            key: c.key,
            originalKey: c.key,
            name: c.name,
            set: c.set,
            number: c.number,
            qty: 2,
            dfc: false,
            thumbnailUrl: c.thumbnailUrl,
            identity: 'O-bolt',
          ),
          PreviewCard(
            key: const CardKey('sta-42'),
            originalKey: c.key,
            name: c.name,
            set: 'sta',
            number: '42',
            qty: 2,
            dfc: false,
            thumbnailUrl: Uri.parse('https://c/normal/sta_42.jpg'),
            identity: 'O-bolt',
          ),
        ] else
          c,
    ],
  ),
);

/// L2 : préférence française, Nadier ouvert, CMM 641 n'existe qu'en
/// anglais.
final _l2 = _state(
  (p) => p.copyWith(
    preferredLanguage: CardLanguage.fr,
    open: const CardKey('cmm-641'),
    printings: PrintingsLoad.ready,
    catalogs: {'O-nadier': _nadier},
    printLanguages: {
      const CardKey('cmm-641'): const [
        PrintLanguage(CardLanguage.en, lowRes: false),
      ],
    },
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
      ('a1-grille', _a1),
      ('a2-impressions', _a2),
      ('a3-grande-carte', _a3),
      ('p2-repartie', _p2),
      ('l2-langue', _l2),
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
            home: RepaintBoundary(
              key: _key,
              child: BlocProvider<ForgeCubit>.value(
                value: cubit,
                child: const ForgePage(thumbnailImage: _thumb, isWeb: false),
              ),
            ),
          ),
        );
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
