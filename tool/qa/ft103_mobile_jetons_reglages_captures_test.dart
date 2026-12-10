// FT-103 (lot 7c) : captures des jetons du deck dans l'Aperçu (MB11) et des
// Réglages (MB12), sombre et clair, rendues par le moteur Flutter avec les
// polices embarquées, en 390 × 844 comme la maquette (barre d'état 47, barre
// d'accueil 34). Hors suite : lancé à la main
// (`flutter test tool/qa/ft103_mobile_jetons_reglages_captures_test.dart
// [--dart-define=OUT=…]`), il écrit dans refs/maquette/qa/ft103/ (ou dans
// OUT).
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
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../test/support/fixtures.dart';
import '../../test/support/forge_fakes.dart';
import '../../test/support/web_home_support.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _size = Size(390, 844);
const _imgDir = 'refs/maquette/agrandir-img';
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft103',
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

PreviewToken _token(String name, String set, String number, int qty) =>
    PreviewToken(
      card: PreviewCard(
        key: CardKey('$set-$number'),
        originalKey: CardKey('$set-$number'),
        name: name,
        set: set,
        number: number,
        qty: qty,
        dfc: false,
        thumbnailUrl: Uri.parse('https://c/normal/${set}_$number.jpg'),
        identity: 'O-$set$number',
      ),
      kind: CardKind.token,
      enabled: true,
    );

/// MB11 : Treasure ×3 et Soldier, simple face.
final _mb11 = _state(
  (p) => p.copyWith(
    tokens: [
      _token('Treasure', 'tafr', '15', 3),
      _token('Soldier', 'tmkc', '3', 1),
    ],
    tokenDuplex: false,
  ),
);

/// MB12 : Réglages de la maquette (massicot, A4, 1 mm, bord long, recto,
/// dos classique, anglais, neutre, 312 Mo).
final _mb12 = const ForgeState(
  settings: ForgeSettings(
    outputDir: '/data/user/0/app/Documents/proxyforge',
    model: 'upscayl-standard-4x',
    print: PrintSettings(
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      duplex: Duplex.longEdge,
      backPreset: BackPreset.classic,
    ),
  ),
  engine: readyEngine,
  cache: CacheStats(path: '/c', bytes: 312000000, imageCount: 412),
  settingsOpen: true,
  input: PastedDecklist('1 Sol Ring (C21) 263'),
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
    for (final (name, state, tokens) in [
      ('mb11-jetons', _mb11, true),
      ('mb12-reglages', _mb12, false),
    ]) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
        tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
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
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.iOS),
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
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
        if (tokens) {
          // MB11 : la section Jetons en haut de la grille.
          await tester.scrollUntilVisible(
            find.byKey(MobileKeys.tokenHeader),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await Scrollable.ensureVisible(
            tester.element(find.byKey(MobileKeys.tokenHeader)),
            alignment: 0,
          );
          await tester.pump();
        }
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
