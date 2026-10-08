import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/models/print_event.dart';
import 'package:proxyforge/features/token_print/domain/ports/printer_link.dart';
import 'package:proxyforge/features/token_print/domain/thermal_print_job.dart';

const _pause = [0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x10, 0x70, 0xFF];
const _resume = [0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x00, 0x00, 0xFF];

class _FakeConnection implements PrinterConnection {
  _FakeConnection({this.failOnWrite});

  @override
  int get maxChunk => 100;
  final Object? failOnWrite;

  final writes = <List<int>>[];
  final notify = StreamController<List<int>>.broadcast();
  final lost = Completer<void>();
  var closed = false;

  @override
  Stream<List<int>> get notifications => notify.stream;

  @override
  Future<void> get disconnected => lost.future;

  @override
  Future<void> write(List<int> chunk) async {
    if (failOnWrite != null) throw failOnWrite!;
    writes.add(List.of(chunk));
  }

  @override
  Future<void> close() async => closed = true;
}

List<int> _bytes(int n) => [for (var i = 0; i < n; i++) i & 0xFF];

/// EN-002 AC-6 : envoi paquet par paquet, contrôle de flux, échecs.
void main() {
  const job = ThermalPrintJob();

  group('EN-002 AC-6 — envoi', () {
    test(
      'AC-6 - chunks, pacing, progress, completion (FT-072 : liaison gardée)',
      () {
        fakeAsync((async) {
          final link = _FakeConnection();
          final events = <PrintEvent>[];
          var done = false;
          job
              .run(_bytes(250), link)
              .listen(events.add, onDone: () => done = true);

          async.flushMicrotasks();
          expect(link.writes, hasLength(1));
          async.elapse(ThermalPrintJob.defaultChunkDelay);
          expect(link.writes, hasLength(2));
          async.elapse(ThermalPrintJob.defaultChunkDelay);

          expect(link.writes.map((w) => w.length), [100, 100, 50]);
          expect(link.writes.expand((w) => w), _bytes(250));
          expect(events, const [
            PrintProgress(sent: 100, total: 250),
            PrintProgress(sent: 200, total: 250),
            PrintProgress(sent: 250, total: 250),
            PrintCompleted(),
          ]);
          expect(done, isTrue);
          expect(
            link.closed,
            isFalse,
            reason: 'FT-072 : le Cubit garde la liaison',
          );
        });
      },
    );

    test('AC-6 - pause notification holds sending until resume', () {
      fakeAsync((async) {
        final link = _FakeConnection();
        final events = <PrintEvent>[];
        job.run(_bytes(250), link).listen(events.add);

        async.flushMicrotasks();
        link.notify.add(_pause);
        async.elapse(const Duration(seconds: 5));
        expect(link.writes, hasLength(1));

        link.notify.add(_resume);
        async.elapse(const Duration(seconds: 1));
        expect(link.writes, hasLength(3));
        expect(events.last, const PrintCompleted());
        // FT-072 AC-5 : la pause et la reprise sont signalées.
        expect(events, const [
          PrintProgress(sent: 100, total: 250),
          PrintPaused(),
          PrintResumed(),
          PrintProgress(sent: 200, total: 250),
          PrintProgress(sent: 250, total: 250),
          PrintCompleted(),
        ]);
      });
    });

    test('AC-6 - pause longer than 15 s fails as stalled', () {
      fakeAsync((async) {
        final link = _FakeConnection();
        Object? error;
        job
            .run(_bytes(250), link)
            .listen((_) {}, onError: (Object e) => error = e);

        async.flushMicrotasks();
        link.notify.add(_pause);
        async.elapse(const Duration(seconds: 16));

        expect(error, const PrinterFailure(PrinterFailureReason.stalled));
        expect(link.writes, hasLength(1));
        expect(link.closed, isFalse);
      });
    });

    test('AC-6 - write error fails as writeFailed', () {
      fakeAsync((async) {
        final link = _FakeConnection(failOnWrite: StateError('gatt'));
        Object? error;
        job
            .run(_bytes(10), link)
            .listen((_) {}, onError: (Object e) => error = e);

        async.flushMicrotasks();

        expect(error, const PrinterFailure(PrinterFailureReason.writeFailed));
        expect(link.closed, isFalse);
      });
    });

    test('AC-6 - disconnection fails as disconnected', () {
      fakeAsync((async) {
        final link = _FakeConnection();
        Object? error;
        job
            .run(_bytes(250), link)
            .listen((_) {}, onError: (Object e) => error = e);

        async.flushMicrotasks();
        link.lost.complete();
        async.elapse(const Duration(seconds: 1));

        expect(error, const PrinterFailure(PrinterFailureReason.disconnected));
        expect(link.writes, hasLength(1));
        expect(link.closed, isFalse);
      });
    });

    test('AC-6 - disconnection during a pause fails at once', () {
      fakeAsync((async) {
        final link = _FakeConnection();
        Object? error;
        job
            .run(_bytes(250), link)
            .listen((_) {}, onError: (Object e) => error = e);

        async.flushMicrotasks();
        link.notify.add(_pause);
        async.elapse(const Duration(seconds: 1));
        link.lost.complete();
        async.flushMicrotasks();

        expect(error, const PrinterFailure(PrinterFailureReason.disconnected));
      });
    });
  });
}
