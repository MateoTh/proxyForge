import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/cat_printer_protocol.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/models/thermal_settings.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/bluetooth_access.dart';
import 'package:proxyforge/features/token_print/domain/ticket_series.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';

import '../../../support/token_print_fakes.dart';

const _gb03 = SavedPrinter(id: 'aa', name: 'GB03');

/// Octets attendus pour [tickets] tickets blancs 384 × 536 en série.
int _bytesFor(int tickets, [ThermalSettings s = const ThermalSettings()]) =>
    CatPrinterProtocol.encode(
      stackTickets([for (var i = 0; i < tickets; i++) MonoBitmap(384, 536)]),
      s,
    ).length;

/// FT-072 AC-1 à AC-4 : imprimante, liaison, impression, échecs.
void main() {
  late TokenPrintHarness h;
  late TokenPrintCubit cubit;

  Future<void> settle() => pumpEventQueue(times: 200);

  /// Attend que l'envoi ait commencé (l'envoi n'écoute l'imprimante qu'à
  /// partir de là : une notification plus précoce serait perdue).
  Future<void> untilSending() async {
    for (var i = 0; i < 50 && h.link.last.written.isEmpty; i++) {
      await pumpEventQueue(times: 1);
    }
  }

  const pause = [0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x10, 0x70, 0xFF];
  const resume = [0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x00, 0x00, 0xFF];

  Future<void> build({TokenPrintPrefs prefs = const TokenPrintPrefs()}) async {
    h = TokenPrintHarness(prefs: prefs);
    cubit = h.build();
    await cubit.start();
  }

  Future<void> addTreasure(int quantity) async {
    await cubit.search('treasure');
    await cubit.openPreview(cubit.state.results.first);
    cubit.setPreviewQuantity(quantity);
    cubit.addPreviewToSeries();
  }

  tearDown(() => cubit.close());

  group('FT-072 AC-1 — choix de l\'imprimante', () {
    test('AC-1 - scan classifies devices, then done', () async {
      await build();

      await cubit.openPrinterPicker();
      await settle();

      final picker = cubit.state.picker!;
      expect(picker.status, PickerStatus.done);
      expect(picker.compatible.map((d) => d.name), ['GB03']);
      expect(picker.unsupported.map((d) => d.name), ['MXW01']);
      expect(picker.others.map((d) => d.name), ['JBL Flip 5']);
      expect(picker.othersOpen, isFalse);
      cubit.toggleOtherDevices();
      expect(cubit.state.picker!.othersOpen, isTrue);
    });

    test('AC-1 - scanning while the scan runs', () async {
      await build();
      h.link.holdScan = true;

      await cubit.openPrinterPicker();

      expect(cubit.state.picker!.status, PickerStatus.scanning);
    });

    test('AC-1 - no printer found', () async {
      await build();
      h.link.devices = const [];

      await cubit.openPrinterPicker();
      await settle();

      expect(cubit.state.picker!.status, PickerStatus.notFound);
      await cubit.rescan();
      await settle();
      expect(h.link.scans, 2);
    });

    test('AC-1 - Bluetooth off, scan resumes when it is back', () async {
      await build();
      h.access.availability = BluetoothAvailability.off;

      await cubit.openPrinterPicker();
      expect(cubit.state.picker!.status, PickerStatus.bluetoothOff);
      expect(h.link.scans, 0);

      h.access.changesController.add(BluetoothAvailability.ready);
      await settle();
      expect(h.link.scans, 1);
      expect(cubit.state.picker!.status, PickerStatus.done);
    });

    test('AC-1 - no Bluetooth at all: unsupported', () async {
      await build();
      h.access.availability = BluetoothAvailability.unsupported;

      await cubit.openPrinterPicker();

      expect(cubit.state.picker!.status, PickerStatus.unsupported);
      expect(h.link.scans, 0);
    });

    test('AC-1 - permission denied, open settings', () async {
      await build();
      h.access.availability = BluetoothAvailability.denied;

      await cubit.openPrinterPicker();
      expect(cubit.state.picker!.status, PickerStatus.denied);

      await cubit.openBluetoothSettings();
      expect(h.access.settingsOpened, 1);
    });

    test('AC-1 - choosing GB03 saves, connects and closes', () async {
      await build();
      await cubit.openPrinterPicker();
      await settle();

      await cubit.chooseDevice(cubit.state.picker!.compatible.single);

      expect(cubit.state.picker, isNull);
      expect(cubit.state.prefs.printer, _gb03);
      expect(h.prefsStore.prefs.printer, _gb03);
      expect(cubit.state.linkStatus, PrinterLinkStatus.connected);
      expect(cubit.state.linkedName, 'GB03');
    });

    test('AC-1 - unsupported device is refused', () async {
      await build();
      await cubit.openPrinterPicker();
      await settle();

      await cubit.chooseDevice(cubit.state.picker!.unsupported.single);

      expect(cubit.state.picker, isNotNull);
      expect(cubit.state.prefs.printer, isNull);
      expect(h.link.connected, isEmpty);
    });
  });

  group('FT-072 AC-2 — liaison', () {
    test('AC-2 - entering the screen reconnects the saved printer', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));

      final entering = cubit.enterTokens();
      expect(cubit.state.linkStatus, PrinterLinkStatus.connecting);
      await entering;

      expect(cubit.state.linkStatus, PrinterLinkStatus.connected);
      expect(h.link.connected.single.id, 'aa');
    });

    test('AC-2 - unreachable saved printer: none', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      h.link.connectError = const PrinterFailure(
        PrinterFailureReason.connectFailed,
      );

      await cubit.enterTokens();

      expect(cubit.state.linkStatus, PrinterLinkStatus.none);
      expect(cubit.state.prefs.printer, _gb03, reason: 'still associated');
    });

    test('AC-2 - link lost: none', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await cubit.enterTokens();

      h.link.last.lost.complete();
      await settle();

      expect(cubit.state.linkStatus, PrinterLinkStatus.none);
    });

    test('AC-2 - forget disconnects and clears; density persists', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await cubit.enterTokens();

      await cubit.setDensity(ThermalDensity.dark);
      expect(h.prefsStore.prefs.density, ThermalDensity.dark);

      await cubit.forgetPrinter();
      expect(h.link.last.closed, isTrue);
      expect(cubit.state.prefs.printer, isNull);
      expect(h.prefsStore.prefs.printer, isNull);
      expect(h.prefsStore.prefs.density, ThermalDensity.dark);
      expect(cubit.state.linkStatus, PrinterLinkStatus.none);
    });

    test('AC-2 - settings open and close', () async {
      await build();

      cubit.openPrintSettings();
      expect(cubit.state.printSettingsOpen, isTrue);
      expect(cubit.back(), isTrue);
      expect(cubit.state.printSettingsOpen, isFalse);
    });

    test('AC-2 - close disconnects', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await cubit.enterTokens();
      final connection = h.link.last;

      await cubit.close();

      expect(connection.closed, isTrue);
      cubit = h.build();
    });
  });

  group('FT-072 AC-3 — impression', () {
    test('AC-3 - no associated printer opens the picker', () async {
      await build();
      await addTreasure(2);

      await cubit.printSeries();

      expect(cubit.state.picker, isNotNull);
      expect(cubit.state.print, isNull);
    });

    test('AC-3 - series: connects, sends the strip, done', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(2);

      await cubit.printSeries();
      expect(cubit.state.print!.status, PrintRunStatus.running);
      expect(cubit.state.print!.total, 2);
      await settle();

      final run = cubit.state.print!;
      expect(run.status, PrintRunStatus.done);
      expect(run.printerName, 'GB03');
      expect(run.distinctTokens, 1);
      expect(h.link.last.written.length, _bytesFor(2));
      expect(cubit.state.series, isNotEmpty, reason: 'series kept');
    });

    test('AC-3 - progress: ticket k / n, copy “2 sur 4”', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(4);
      await cubit.enterTokens();
      final seen = <(int, int, int)>{};
      final sub = cubit.stream.listen((s) {
        final run = s.print;
        if (run != null && run.status == PrintRunStatus.running) {
          seen.add((run.current, run.currentCopy, run.currentCopies));
        }
      });

      await cubit.printSeries();
      await settle();
      await sub.cancel();

      expect(seen, containsAll([(0, 1, 4), (1, 2, 4), (3, 4, 4)]));
    });

    test('AC-3 - density goes to the printer', () async {
      await build(
        prefs: const TokenPrintPrefs(
          printer: _gb03,
          density: ThermalDensity.dark,
        ),
      );
      await addTreasure(1);

      await cubit.printSeries();
      await settle();

      // Trame AF (énergie) en 4e position : 16000 = 0x3E80.
      final w = h.link.last.written;
      expect(w.sublist(27, 35), [
        0x51,
        0x78,
        0xAF,
        0x00,
        0x02,
        0x00,
        0x80,
        0x3E,
      ]);
    });

    test('AC-3 - pause then resume', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(1);
      await cubit.enterTokens();
      final connection = h.link.last;
      final statuses = <PrintRunStatus>[];
      final sub = cubit.stream.listen((s) {
        final st = s.print?.status;
        if (st != null && (statuses.isEmpty || statuses.last != st)) {
          statuses.add(st);
        }
      });

      await cubit.printSeries();
      await untilSending();
      connection.notify.add(pause);
      await settle();
      connection.notify.add(resume);
      await settle();
      await sub.cancel();

      expect(statuses, [
        PrintRunStatus.running,
        PrintRunStatus.paused,
        PrintRunStatus.running,
        PrintRunStatus.done,
      ]);
    });

    test('AC-3 - print now: preview × quantity, series untouched', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await cubit.search('treasure');
      await cubit.openPreview(cubit.state.results.first);
      cubit.setPreviewQuantity(3);

      await cubit.printNow();
      await settle();

      expect(cubit.state.preview, isNull);
      expect(cubit.state.series, isEmpty);
      expect(cubit.state.print!.total, 3);
      expect(h.link.last.written.length, _bytesFor(3));
    });

    test('AC-3 - cancel stops and sends the clean tail', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(3);
      await cubit.enterTokens();
      final connection = h.link.last;

      await cubit.printSeries();
      await untilSending();
      connection.notify.add(pause);
      await settle();
      await cubit.cancelPrint();

      expect(cubit.state.print, isNull);
      final tail = CatPrinterProtocol.abortTail(const ThermalSettings());
      final w = connection.written;
      expect(w.sublist(w.length - tail.length), tail);
      expect(w.length, lessThan(_bytesFor(3)));
    });
  });

  group('FT-072 AC-4 — échecs et reprise', () {
    test('AC-4 - connection failure', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(1);
      h.link.connectError = const PrinterFailure(
        PrinterFailureReason.connectFailed,
      );

      await cubit.printSeries();
      await settle();

      expect(cubit.state.print!.status, PrintRunStatus.failed);
      expect(cubit.state.print!.reason, PrinterFailureReason.connectFailed);
    });

    test('AC-4 - link lost during ticket 2 / 3, retry resumes at 2', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(3);
      await cubit.enterTokens();
      // Coupe pendant les lignes du deuxième ticket.
      h.link.last.failAfter =
          CatPrinterProtocol.headerLength +
          (536 + seriesGap + 100) * CatPrinterProtocol.rowFrameLength;

      await cubit.printSeries();
      await settle();

      final failed = cubit.state.print!;
      expect(failed.status, PrintRunStatus.failed);
      expect(failed.reason, PrinterFailureReason.disconnected);
      expect(failed.current, 1);
      expect(cubit.state.linkStatus, PrinterLinkStatus.none);

      await cubit.retryPrint();
      await settle();

      expect(cubit.state.print!.status, PrintRunStatus.done);
      expect(h.link.connections, hasLength(2));
      expect(h.link.last.written.length, _bytesFor(2));
    });

    test('AC-4 - stalled printer (pause longer than the timeout)', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(1);
      await cubit.enterTokens();

      await cubit.printSeries();
      await untilSending();
      h.link.last.notify.add(pause);
      await Future<void>.delayed(TokenPrintHarness.pauseTimeout * 3);
      await settle();

      expect(cubit.state.print!.status, PrintRunStatus.failed);
      expect(cubit.state.print!.reason, PrinterFailureReason.stalled);
    });

    test('AC-4 - back to series, print again, new series', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(2);
      await cubit.printSeries();
      await settle();

      await cubit.printAgain();
      await settle();
      expect(cubit.state.print!.status, PrintRunStatus.done);
      expect(h.link.last.written.length, 2 * _bytesFor(2));

      cubit.closePrint();
      expect(cubit.state.print, isNull);
      expect(cubit.state.series, isNotEmpty);

      await cubit.printSeries();
      await settle();
      cubit.newSeries();
      expect(cubit.state.print, isNull);
      expect(cubit.state.series, isEmpty);
    });

    test('AC-4 - back: running is kept, done closes', () async {
      await build(prefs: const TokenPrintPrefs(printer: _gb03));
      await addTreasure(1);
      await cubit.enterTokens();
      await cubit.printSeries();
      await untilSending();
      h.link.last.notify.add(pause);
      await settle();

      expect(cubit.back(), isTrue);
      expect(cubit.state.print, isNotNull);

      h.link.last.notify.add(resume);
      await settle();
      expect(cubit.state.print!.status, PrintRunStatus.done);
      expect(cubit.back(), isTrue);
      expect(cubit.state.print, isNull);
    });
  });
}
