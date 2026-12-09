// FT-104 — jetons thermiques recomposés (TH1 à TH5).
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/printer_link.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_formats.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_keys.dart';
import 'package:proxyforge/features/token_print/presentation/mobile/token_print_page.dart';

import '../../../support/images.dart';

class _MockCubit extends MockCubit<TokenPrintState>
    implements TokenPrintCubit {}

const _phone = Size(390, 844);

// PNG 1 × 1 transparent.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

TokenArt _art(String name, String set, String number) => TokenArt(
  name: name,
  typeLine: 'Token Creature',
  set: set,
  number: number,
  artCropUrl: Uri.parse('https://c/art/${set}_$number.jpg'),
  artist: 'Someone',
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

PrintRunState _run(PrintRunStatus status, {PrinterFailureReason? reason}) =>
    PrintRunState(
      tickets: _tickets,
      status: status,
      printerName: 'GB03',
      current: 4,
      fraction: 5 / 12,
      reason: reason,
    );

const _devices = [
  PrinterDevice(id: 'a', name: 'GB03'),
  PrinterDevice(id: 'b', name: 'MX06'),
  PrinterDevice(id: 'c', name: 'MXW01'),
  PrinterDevice(id: 'd', name: 'JBL Flip'),
  PrinterDevice(id: 'e', name: 'Pixel Buds'),
  PrinterDevice(id: 'f', name: 'Mi Band'),
];

Future<_MockCubit> _pump(WidgetTester tester, TokenPrintState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<TokenPrintState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<TokenPrintCubit>.value(
        value: cubit,
        child: TokenPrintPage(thumbnailImage: fakeThumbnail, onHome: () {}),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

/// Hauteur visible d'un bouton Material (la zone de clic fait 48).
double _buttonHeight(WidgetTester tester, Key key) => tester
    .getSize(
      find.descendant(of: find.byKey(key), matching: find.byType(Material)),
    )
    .height;

Finder _in(Key key, String text) =>
    find.descendant(of: find.byKey(key), matching: find.text(text));

void main() {
  setUpAll(() => registerFallbackValue(_devices.first));

  test('FT-104 copy', () {
    expect(changePrinterLabel, 'Changer');
    expect(printLabel, 'Imprimer');
    expect(
      ticketPreviewNote,
      'Ticket 48 × 67 mm, noir et blanc, affiché tel qu’imprimé.',
    );
    expect(connectedDeviceLabel, 'Compatible · connectée');
    expect(nearbyDevicesLabel(3), '3 appareils Bluetooth à proximité');
    expect(nearbyDevicesLabel(1), '1 appareil Bluetooth à proximité');
    expect(printCounterValue(5, 12), '5 / 12');
    expect(printCounterUnit(12), 'jetons');
    expect(printCounterUnit(1), 'jeton');
    final (title, body) = printFailureCopy(
      PrintFailureKind.lost,
      'GB03',
      5,
      12,
    );
    expect(title, 'Connexion perdue avec GB03');
    expect(
      body,
      'Impression arrêtée au jeton 5 / 12. Rapproche le téléphone de '
      'l’imprimante. La série est conservée : « Réessayer » reprend au '
      'premier jeton non imprimé.',
    );
  });

  group('FT-104 AC-1 — TH1 série', () {
    testWidgets('Band, field, rows and footer', (tester) async {
      final cubit = await _pump(tester, _connected);
      when(cubit.openPrinterPicker).thenAnswer((_) async {});
      when(cubit.printSeries).thenAnswer((_) async {});
      when(cubit.openStrip).thenAnswer((_) async {});

      final band = tester.getRect(find.byKey(TokenPrintKeys.printerBand));
      expect(band.height, 52);
      expect(band.width, _phone.width);
      expect(_in(TokenPrintKeys.printerBand, 'GB03'), findsOneWidget);
      expect(_in(TokenPrintKeys.printerBand, 'connectée'), findsOneWidget);
      expect(_in(TokenPrintKeys.printerBand, 'Changer'), findsOneWidget);
      expect(tester.getSize(find.byKey(TokenPrintKeys.searchBox)).height, 44);

      expect(
        tester.getSize(find.byKey(TokenPrintKeys.seriesRow(0))).height,
        greaterThanOrEqualTo(72),
      );
      expect(find.text('×4'), findsNothing);
      expect(find.text('TAFR 15'), findsNothing);
      expect(find.byKey(TokenPrintKeys.seriesRemove(0)), findsOneWidget);

      expect(
        tester.widget<Text>(find.byKey(TokenPrintKeys.seriesCount)).data,
        '5 jetons · 12 tickets',
      );
      expect(
        tester.widget<Text>(find.byKey(TokenPrintKeys.paperLine)).data,
        '≈ 84 cm de papier',
      );
      expect(_in(TokenPrintKeys.printSeries, 'Imprimer'), findsOneWidget);
      expect(_buttonHeight(tester, TokenPrintKeys.printSeries), 48);
      expect(_buttonHeight(tester, TokenPrintKeys.stripButton), 48);
      expect(find.text('SÉRIE'), findsNothing);
      expect(find.textContaining('Imprimer la série'), findsNothing);

      await tester.tap(find.byKey(TokenPrintKeys.printSeries));
      verify(cubit.printSeries).called(1);
      await tester.tap(find.byKey(TokenPrintKeys.stripButton));
      verify(cubit.openStrip).called(1);
      await tester.tap(find.byKey(TokenPrintKeys.printerBand));
      verify(cubit.openPrinterPicker).called(1);
    });

    testWidgets('Empty series: no count line, inert footer', (tester) async {
      final cubit = await _pump(
        tester,
        const TokenPrintState(prefsLoaded: true),
      );
      expect(find.byKey(TokenPrintKeys.seriesCount), findsNothing);
      expect(_in(TokenPrintKeys.printerBand, 'Aucune imprimante'), findsOne);
      expect(_in(TokenPrintKeys.printerBand, 'Choisir'), findsOneWidget);
      await tester.tap(find.byKey(TokenPrintKeys.printSeries));
      verifyNever(cubit.printSeries);
    });
  });

  group('FT-104 AC-2 — TH2 aperçu', () {
    testWidgets('Header, ticket 220, note, counter 44, actions', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _connected.copyWith(
          preview: () => TicketPreview(
            art: _arts.first,
            status: TicketPreviewStatus.ready,
            bitmap: MonoBitmap(384, 536),
            png: _png,
          ),
        ),
      );
      expect(_in(TokenPrintKeys.previewSheet, 'Treasure'), findsOneWidget);
      expect(find.text('Token Creature'), findsNothing);
      expect(find.text('Someone'), findsNothing);
      expect(
        tester.getSize(find.byKey(TokenPrintKeys.previewTicket)).width,
        220,
      );
      expect(find.text(ticketPreviewNote), findsOneWidget);
      expect(tester.getSize(find.byKey(TokenPrintKeys.previewPlus)).height, 44);
      expect(find.byKey(TokenPrintKeys.previewPrintNow), findsOneWidget);
      await tester.tap(find.byKey(TokenPrintKeys.previewAdd));
      verify(cubit.addPreviewToSeries).called(1);
    });
  });

  group('FT-104 AC-3 — TH3 imprimante', () {
    testWidgets('Rows of 60, linked printer, others', (tester) async {
      final cubit = await _pump(
        tester,
        _connected.copyWith(
          picker: () => const PrinterPickerState(
            status: PickerStatus.done,
            devices: _devices,
          ),
        ),
      );
      when(() => cubit.chooseDevice(any())).thenAnswer((_) async {});
      expect(
        tester.getSize(find.byKey(TokenPrintKeys.deviceRow('a'))).height,
        greaterThanOrEqualTo(60),
      );
      expect(
        _in(TokenPrintKeys.deviceRow('a'), 'Compatible · connectée'),
        findsOneWidget,
      );
      expect(_in(TokenPrintKeys.deviceRow('b'), 'Compatible'), findsOneWidget);
      expect(find.text('Modèle non pris en charge'), findsOneWidget);
      expect(
        _in(TokenPrintKeys.otherDevices, '3 appareils Bluetooth à proximité'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(TokenPrintKeys.deviceRow('b')));
      verify(() => cubit.chooseDevice(_devices[1])).called(1);
    });
  });

  group('FT-104 AC-4 — TH4 impression', () {
    testWidgets('Counter, bar, current ticket, help, cancel', (tester) async {
      final cubit = await _pump(
        tester,
        _connected.copyWith(print: () => _run(PrintRunStatus.running)),
      );
      when(cubit.cancelPrint).thenAnswer((_) async {});
      expect(_in(TokenPrintKeys.printCounter, '5 / 12'), findsOneWidget);
      expect(_in(TokenPrintKeys.printCounter, 'jetons'), findsOneWidget);
      expect(find.text('Soldier · 1 sur 3'), findsOneWidget);
      expect(find.text(keepAppOpenLabel), findsOneWidget);
      expect(find.byKey(const Key('tokenPrint.print.ticket')), findsNothing);
      expect(find.textContaining('Impression — jeton'), findsNothing);
      await tester.tap(find.byKey(TokenPrintKeys.printCancel));
      verify(cubit.cancelPrint).called(1);
    });
  });

  group('FT-104 AC-5 — TH5 connexion perdue', () {
    testWidgets('Display title, resume sentence, actions', (tester) async {
      final cubit = await _pump(
        tester,
        _connected.copyWith(
          print: () => _run(
            PrintRunStatus.failed,
            reason: PrinterFailureReason.disconnected,
          ),
        ),
      );
      when(cubit.retryPrint).thenAnswer((_) async {});
      expect(find.text('Connexion perdue avec GB03'), findsOneWidget);
      expect(
        find.textContaining('reprend au premier jeton non imprimé'),
        findsOneWidget,
      );
      expect(find.textContaining('La liaison Bluetooth'), findsNothing);
      await tester.tap(find.byKey(TokenPrintKeys.printRetry));
      verify(cubit.retryPrint).called(1);
      await tester.tap(find.byKey(TokenPrintKeys.printBack));
      verify(cubit.closePrint).called(1);
    });
  });
}
