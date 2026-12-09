// FT-104 (lot 7d) : captures des jetons thermiques (TH1 série prête, TH2
// aperçu d'un ticket, TH3 choix de l'imprimante, TH4 impression en cours, TH5
// connexion perdue), sombre et clair, rendues par le moteur Flutter avec les
// polices embarquées, en 390 × 844 comme la maquette (barre d'état 47, barre
// d'accueil 34). Hors suite : lancé à la main
// (`flutter test tool/qa/ft104_jetons_thermiques_captures_test.dart
// [--dart-define=OUT=…]`), il écrit dans refs/maquette/qa/ft104/ (ou dans
// OUT).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/printer_link.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_page.dart';

import '../../test/support/web_home_support.dart';

class _MockCubit extends MockCubit<TokenPrintState>
    implements TokenPrintCubit {}

const _size = Size(390, 844);
const _out = String.fromEnvironment(
  'OUT',
  defaultValue: 'refs/maquette/qa/ft104',
);

/// Ticket figuré : une image de la maquette, à défaut du ticket composé.
final Uint8List _png = File('refs/maquette/agrandir-img/2ed_162.jpg')
    .readAsBytesSync();

TokenArt _art(String name, String set, String number) => TokenArt(
  name: name,
  typeLine: 'Token Creature',
  set: set,
  number: number,
  artCropUrl: Uri.parse('https://c/art/${set}_$number.jpg'),
);

final _arts = [
  _art('Treasure', 'tafr', '15'),
  _art('Soldier', 'tmkc', '3'),
  _art('Food', 'tmid', '3'),
  _art('Clue', 'tsnc', '1'),
  _art('Goblin', 'tm21', '12'),
];
const _quantities = [4, 3, 2, 2, 1];

final _series = [
  for (var i = 0; i < _arts.length; i++)
    SeriesItem(
      art: _arts[i],
      quantity: _quantities[i],
      bitmap: MonoBitmap(384, 536),
      png: _png,
    ),
];

final _connected = TokenPrintState(
  prefs: const TokenPrintPrefs(
    printer: SavedPrinter(id: 'a', name: 'GB03'),
  ),
  prefsLoaded: true,
  series: _series,
  linkStatus: PrinterLinkStatus.connected,
  linkedName: 'GB03',
);

final _tickets = [
  for (final item in _series)
    for (var copy = 1; copy <= item.quantity; copy++)
      PrintTicket(
        art: item.art,
        bitmap: item.bitmap,
        png: item.png,
        copy: copy,
        copies: item.quantity,
      ),
];

final _states = <(String, TokenPrintState)>[
  ('th1-serie', _connected),
  (
    'th2-apercu',
    _connected.copyWith(
      preview: () => TicketPreview(
        art: _arts.first,
        status: TicketPreviewStatus.ready,
        bitmap: MonoBitmap(384, 536),
        png: _png,
      ),
    ),
  ),
  (
    'th3-imprimante',
    _connected.copyWith(
      picker: () => const PrinterPickerState(
        status: PickerStatus.done,
        devices: [
          PrinterDevice(id: 'a', name: 'GB03'),
          PrinterDevice(id: 'b', name: 'MX06'),
          PrinterDevice(id: 'c', name: 'MXW01'),
          PrinterDevice(id: 'd', name: 'JBL Flip'),
          PrinterDevice(id: 'e', name: 'Pixel Buds'),
          PrinterDevice(id: 'f', name: 'Mi Band'),
        ],
      ),
    ),
  ),
  (
    'th4-impression',
    _connected.copyWith(
      print: () => PrintRunState(
        tickets: _tickets,
        status: PrintRunStatus.running,
        printerName: 'GB03',
        current: 4,
        fraction: 5 / 12,
      ),
    ),
  ),
  (
    'th5-connexion',
    _connected.copyWith(
      print: () => PrintRunState(
        tickets: _tickets,
        status: PrintRunStatus.failed,
        printerName: 'GB03',
        current: 4,
        fraction: 5 / 12,
        reason: PrinterFailureReason.disconnected,
      ),
    ),
  ),
];

final _key = GlobalKey();

Future<void> _shoot(WidgetTester tester, String name) async {
  for (var i = 0; i < 3; i++) {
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
    for (final (name, state) in _states) {
      testWidgets('$name ${b.name}', (tester) async {
        tester.view.physicalSize = _size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
        tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
        addTearDown(tester.view.reset);
        final cubit = _MockCubit();
        whenListen(
          cubit,
          const Stream<TokenPrintState>.empty(),
          initialState: state,
        );
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: forgeTheme(b).copyWith(platform: TargetPlatform.iOS),
            builder: (context, child) =>
                RepaintBoundary(key: _key, child: child),
            home: BlocProvider<TokenPrintCubit>.value(
              value: cubit,
              child: TokenPrintPage(
                thumbnailImage: (url) => MemoryImage(_png),
                onHome: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        await _shoot(tester, '$name-${b.name}');
      });
    }
  }
}
