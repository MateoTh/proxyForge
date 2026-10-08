import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../forge/domain/models/scryfall_error.dart';
import '../../domain/cat_printer_protocol.dart';
import '../../domain/models/print_event.dart';
import '../../domain/models/thermal_settings.dart';
import '../../domain/models/token_art.dart';
import '../../domain/models/token_print_prefs.dart';
import '../../domain/ports/art_fetcher.dart';
import '../../domain/ports/bluetooth_access.dart';
import '../../domain/ports/printer_link.dart';
import '../../domain/ports/ticket_composer.dart';
import '../../domain/ports/token_print_prefs_store.dart';
import '../../domain/printer_family.dart';
import '../../domain/series_layout.dart';
import '../../domain/thermal_print_job.dart';
import '../../domain/ticket_series.dart';
import '../../domain/token_search.dart';
import 'token_print_state.dart';

/// Cubit de l'impression thermique de jetons (mobile) : préférences
/// (FT-070), recherche, aperçu, série et bande (FT-071), imprimante et
/// impression (FT-072). Le Cubit garde la liaison BLE ouverte.
class TokenPrintCubit extends Cubit<TokenPrintState> {
  TokenPrintCubit({
    required this.prefsStore,
    required this.tokenSearch,
    required this.fetcher,
    required this.composer,
    required this.access,
    required this.link,
    this.job = const ThermalPrintJob(),
  }) : super(const TokenPrintState());

  final TokenPrintPrefsStore prefsStore;
  final TokenSearch tokenSearch;
  final ArtFetcher fetcher;
  final TicketComposer composer;
  final BluetoothAccess access;
  final PrinterLink link;
  final ThermalPrintJob job;

  PrinterConnection? _connection;
  StreamSubscription<List<PrinterDevice>>? _scan;
  StreamSubscription<BluetoothAvailability>? _availability;
  StreamSubscription<PrintEvent>? _printing;

  static const int maxQuantity = 99;

  /// Charge les préférences persistées (FT-070).
  Future<void> start() async {
    final prefs = await prefsStore.load();
    emit(state.copyWith(prefs: prefs, prefsLoaded: true));
  }

  // --- Recherche (AC-1) ---------------------------------------------------

  Future<void> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      clearSearch();
      return;
    }
    emit(
      state.copyWith(
        query: q,
        searchStatus: TokenSearchStatus.loading,
        results: const [],
      ),
    );
    try {
      final results = await tokenSearch.search(q);
      if (!_stillLoading(q)) return;
      emit(
        state.copyWith(searchStatus: TokenSearchStatus.done, results: results),
      );
    } on ScryfallError {
      if (!_stillLoading(q)) return;
      emit(state.copyWith(searchStatus: TokenSearchStatus.failed));
    }
  }

  bool _stillLoading(String q) =>
      !isClosed &&
      state.query == q &&
      state.searchStatus == TokenSearchStatus.loading;

  Future<void> retrySearch() => search(state.query);

  void clearSearch() => emit(
    state.copyWith(
      query: '',
      searchStatus: TokenSearchStatus.idle,
      results: const [],
    ),
  );

  // --- Aperçu (AC-2) ------------------------------------------------------

  Future<void> openPreview(TokenArt art) async {
    emit(state.copyWith(preview: () => TicketPreview(art: art)));
    await _compose(art);
  }

  Future<void> retryPreview() async {
    final preview = state.preview;
    if (preview == null) return;
    emit(
      state.copyWith(
        preview: () => preview.copyWith(status: TicketPreviewStatus.loading),
      ),
    );
    await _compose(preview.art);
  }

  Future<void> _compose(TokenArt art) async {
    try {
      final bytes = await fetcher.fetch(art.artCropUrl);
      final bitmap = await composer.compose(art, bytes);
      final png = await composer.png(bitmap);
      final current = state.preview;
      if (isClosed || current == null || current.art != art) return;
      emit(
        state.copyWith(
          preview: () => current.copyWith(
            status: TicketPreviewStatus.ready,
            bitmap: bitmap,
            png: png,
          ),
        ),
      );
    } on Object {
      final current = state.preview;
      if (isClosed || current == null || current.art != art) return;
      emit(
        state.copyWith(
          preview: () => current.copyWith(status: TicketPreviewStatus.failed),
        ),
      );
    }
  }

  void closePreview() => emit(state.copyWith(preview: () => null));

  void setPreviewQuantity(int quantity) {
    final preview = state.preview;
    if (preview == null) return;
    emit(
      state.copyWith(
        preview: () => preview.copyWith(quantity: _clamp(quantity)),
      ),
    );
  }

  // --- Série (AC-3) -------------------------------------------------------

  /// Ajoute le ticket prêt (ou additionne sa quantité), ferme l'aperçu et
  /// efface la recherche ; sans ticket prêt, rien.
  void addPreviewToSeries() {
    final preview = state.preview;
    if (preview == null || !preview.ready) return;
    final key = preview.art.key;
    final series = [...state.series];
    final i = series.indexWhere((s) => s.art.key == key);
    if (i >= 0) {
      series[i] = series[i].withQuantity(
        _clamp(series[i].quantity + preview.quantity),
      );
    } else {
      series.add(
        SeriesItem(
          art: preview.art,
          quantity: preview.quantity,
          bitmap: preview.bitmap!,
          png: preview.png!,
        ),
      );
    }
    emit(
      state.copyWith(
        series: series,
        preview: () => null,
        query: '',
        searchStatus: TokenSearchStatus.idle,
        results: const [],
      ),
    );
  }

  void setSeriesQuantity(String key, int quantity) => emit(
    state.copyWith(
      series: [
        for (final s in state.series)
          s.art.key == key ? s.withQuantity(_clamp(quantity)) : s,
      ],
    ),
  );

  void removeFromSeries(String key) => emit(
    state.copyWith(
      series: [
        for (final s in state.series)
          if (s.art.key != key) s,
      ],
    ),
  );

  // --- Bande (AC-4) -------------------------------------------------------

  Future<void> openStrip() async {
    if (state.series.isEmpty) return;
    emit(state.copyWith(stripOpen: true, stripPng: () => null));
    final strip = stackTickets([
      for (final s in state.series)
        for (var i = 0; i < s.quantity; i++) s.bitmap,
    ]);
    final png = await composer.png(strip);
    if (isClosed || !state.stripOpen) return;
    emit(state.copyWith(stripPng: () => png));
  }

  void closeStrip() =>
      emit(state.copyWith(stripOpen: false, stripPng: () => null));

  /// Retour système : feuille Imprimante, réglages, impression (rien
  /// pendant l'envoi), aperçu, bande, recherche ; `false` s'il n'y avait
  /// rien à fermer (→ Accueil).
  bool back() {
    if (state.picker != null) {
      closePrinterPicker();
      return true;
    }
    if (state.printSettingsOpen) {
      closePrintSettings();
      return true;
    }
    final run = state.print;
    if (run != null) {
      if (run.status == PrintRunStatus.done ||
          run.status == PrintRunStatus.failed) {
        closePrint();
      }
      return true;
    }
    if (state.preview != null) {
      closePreview();
      return true;
    }
    if (state.stripOpen) {
      closeStrip();
      return true;
    }
    if (state.isSearching) {
      clearSearch();
      return true;
    }
    return false;
  }

  static int _clamp(int quantity) => quantity.clamp(1, maxQuantity);

  // --- Imprimante (FT-072 AC-1) -------------------------------------------

  Future<void> openPrinterPicker() async {
    emit(
      state.copyWith(
        picker: () => const PrinterPickerState(status: PickerStatus.scanning),
      ),
    );
    final availability = await access.request();
    if (isClosed || state.picker == null) return;
    await _onAvailability(availability);
    unawaited(_availability?.cancel());
    _availability = access.changes.listen((a) {
      if (state.picker != null) unawaited(_onAvailability(a));
    });
  }

  Future<void> _onAvailability(BluetoothAvailability a) async {
    switch (a) {
      case BluetoothAvailability.ready:
        final status = state.picker?.status;
        if (status == PickerStatus.bluetoothOff ||
            status == PickerStatus.denied ||
            status == PickerStatus.unsupported ||
            _scan == null) {
          await rescan();
        }
      case BluetoothAvailability.off:
        await _stopScan();
        _emitPicker(PickerStatus.bluetoothOff);
      case BluetoothAvailability.denied:
        await _stopScan();
        _emitPicker(PickerStatus.denied);
      case BluetoothAvailability.unsupported:
        await _stopScan();
        _emitPicker(PickerStatus.unsupported);
    }
  }

  void _emitPicker(PickerStatus status, {List<PrinterDevice>? devices}) {
    final picker = state.picker;
    if (isClosed || picker == null) return;
    emit(
      state.copyWith(
        picker: () => picker.copyWith(status: status, devices: devices),
      ),
    );
  }

  Future<void> rescan() async {
    await _stopScan();
    _emitPicker(PickerStatus.scanning, devices: const []);
    _scan = link.scan().listen(
      (devices) => _emitPicker(PickerStatus.scanning, devices: devices),
      onError: (Object _) => _endScan(),
      onDone: _endScan,
    );
  }

  void _endScan() {
    _scan = null;
    final picker = state.picker;
    if (picker == null) return;
    final found = picker.devices.any((d) => d.family != PrinterFamily.unknown);
    _emitPicker(found ? PickerStatus.done : PickerStatus.notFound);
  }

  Future<void> _stopScan() async {
    final scan = _scan;
    _scan = null;
    if (scan == null) return;
    // Sans attendre l'annulation : son futur peut vivre hors de la zone
    // appelante (même raison que dans `ThermalPrintJob`).
    unawaited(scan.cancel());
    await link.stopScan();
  }

  void toggleOtherDevices() {
    final picker = state.picker;
    if (picker == null) return;
    emit(
      state.copyWith(
        picker: () => picker.copyWith(othersOpen: !picker.othersOpen),
      ),
    );
  }

  Future<void> openBluetoothSettings() => access.openSettings();

  void closePrinterPicker() {
    unawaited(_stopScan());
    unawaited(_availability?.cancel());
    _availability = null;
    emit(state.copyWith(picker: () => null));
  }

  /// Associe une imprimante compatible, s'y connecte et ferme la feuille.
  Future<void> chooseDevice(PrinterDevice device) async {
    if (device.family != PrinterFamily.catGbMx) return;
    closePrinterPicker();
    final saved = SavedPrinter(id: device.id, name: device.name);
    await _savePrefs(state.prefs.withPrinter(saved));
    await _disconnect();
    await _connect(saved);
  }

  // --- Liaison (FT-072 AC-2) ----------------------------------------------

  /// À l'ouverture de « Jetons thermiques » : reconnecte l'imprimante
  /// associée, sans bruit si elle ne répond pas.
  Future<void> enterTokens() async {
    final saved = state.prefs.printer;
    if (saved == null || state.linkStatus != PrinterLinkStatus.none) return;
    await _connect(saved);
  }

  /// `true` si la liaison est établie.
  Future<bool> _connect(SavedPrinter printer) async {
    emit(
      state.copyWith(
        linkStatus: PrinterLinkStatus.connecting,
        linkedName: () => printer.name,
      ),
    );
    try {
      final connection = await link.connect(
        PrinterDevice(id: printer.id, name: printer.name),
      );
      if (isClosed) {
        await connection.close();
        return false;
      }
      _connection = connection;
      unawaited(
        connection.disconnected.then((_) {
          if (isClosed || !identical(_connection, connection)) return;
          _connection = null;
          emit(state.copyWith(linkStatus: PrinterLinkStatus.none));
        }),
      );
      emit(state.copyWith(linkStatus: PrinterLinkStatus.connected));
      return true;
    } on Object {
      if (!isClosed) {
        emit(state.copyWith(linkStatus: PrinterLinkStatus.none));
      }
      return false;
    }
  }

  Future<void> _disconnect() async {
    final connection = _connection;
    _connection = null;
    if (connection != null) await connection.close();
    if (!isClosed) {
      emit(state.copyWith(linkStatus: PrinterLinkStatus.none));
    }
  }

  Future<void> forgetPrinter() async {
    await _disconnect();
    await _savePrefs(state.prefs.withPrinter(null));
    emit(state.copyWith(linkedName: () => null));
  }

  Future<void> setDensity(ThermalDensity density) =>
      _savePrefs(state.prefs.withDensity(density));

  Future<void> _savePrefs(TokenPrintPrefs prefs) async {
    emit(state.copyWith(prefs: prefs));
    await prefsStore.save(prefs);
  }

  void openPrintSettings() => emit(state.copyWith(printSettingsOpen: true));

  void closePrintSettings() => emit(state.copyWith(printSettingsOpen: false));

  // --- Impression (FT-072 AC-3 / AC-4) ------------------------------------

  Future<void> printSeries() => _start([
    for (final item in state.series)
      for (var i = 1; i <= item.quantity; i++)
        PrintTicket(
          art: item.art,
          bitmap: item.bitmap,
          png: item.png,
          copy: i,
          copies: item.quantity,
        ),
  ]);

  /// Le ticket de l'aperçu × sa quantité, sans toucher la série.
  Future<void> printNow() async {
    final preview = state.preview;
    if (preview == null || !preview.ready) return;
    closePreview();
    await _start([
      for (var i = 1; i <= preview.quantity; i++)
        PrintTicket(
          art: preview.art,
          bitmap: preview.bitmap!,
          png: preview.png!,
          copy: i,
          copies: preview.quantity,
        ),
    ]);
  }

  Future<void> printAgain() async {
    final run = state.print;
    if (run != null) await _start(run.tickets);
  }

  /// Reprend au ticket qui était en cours d'envoi lors de l'échec.
  Future<void> retryPrint() async {
    final run = state.print;
    if (run != null) await _start(run.tickets, from: run.current);
  }

  Future<void> _start(List<PrintTicket> tickets, {int from = 0}) async {
    if (tickets.isEmpty) return;
    final saved = state.prefs.printer;
    if (saved == null) {
      await openPrinterPicker();
      return;
    }
    unawaited(_printing?.cancel());
    final run = PrintRunState(
      tickets: tickets,
      status: PrintRunStatus.running,
      printerName: saved.name,
      current: from,
    );
    emit(state.copyWith(print: () => run));
    if (_connection == null && !await _connect(saved)) {
      _fail(PrinterFailureReason.connectFailed, from);
      return;
    }
    final connection = _connection!;
    final rest = tickets.sublist(from);
    final bytes = CatPrinterProtocol.encode(
      stackTickets([for (final t in rest) t.bitmap]),
      ThermalSettings(density: state.prefs.density),
    );
    final layout = SeriesLayout(rest.length);
    _printing = job
        .run(bytes, connection)
        .listen(
          (event) => _onPrintEvent(event, from, layout),
          onError: (Object e) {
            final current = state.print?.current ?? from;
            _fail(
              e is PrinterFailure ? e.reason : PrinterFailureReason.writeFailed,
              current,
            );
            if (e is PrinterFailure &&
                e.reason == PrinterFailureReason.disconnected) {
              _connection = null;
              emit(state.copyWith(linkStatus: PrinterLinkStatus.none));
            }
          },
        );
  }

  void _onPrintEvent(PrintEvent event, int from, SeriesLayout layout) {
    final run = state.print;
    if (isClosed || run == null) return;
    switch (event) {
      case PrintProgress(:final sent, :final total):
        emit(
          state.copyWith(
            print: () => run.copyWith(
              current: from + layout.ticketAt(sent),
              fraction: total == 0 ? 1 : sent / total,
            ),
          ),
        );
      case PrintPaused():
        emit(
          state.copyWith(
            print: () => run.copyWith(status: PrintRunStatus.paused),
          ),
        );
      case PrintResumed():
        emit(
          state.copyWith(
            print: () => run.copyWith(status: PrintRunStatus.running),
          ),
        );
      case PrintCompleted():
        _printing = null;
        emit(
          state.copyWith(
            print: () => run.copyWith(
              status: PrintRunStatus.done,
              current: run.total - 1,
              fraction: 1,
            ),
          ),
        );
    }
  }

  void _fail(PrinterFailureReason reason, int current) {
    _printing = null;
    final run = state.print;
    if (isClosed || run == null) return;
    emit(
      state.copyWith(
        print: () => run.copyWith(
          status: PrintRunStatus.failed,
          current: current,
          reason: () => reason,
        ),
      ),
    );
  }

  /// Arrête l'envoi, termine proprement (treillis, avance) et revient à la
  /// série.
  Future<void> cancelPrint() async {
    final printing = _printing;
    _printing = null;
    // L'annulation réveille l'envoi (même en pause) ; inutile de l'attendre.
    unawaited(printing?.cancel());
    final connection = _connection;
    if (connection != null) {
      final tail = CatPrinterProtocol.abortTail(
        ThermalSettings(density: state.prefs.density),
      );
      try {
        final step = connection.maxChunk < 1 ? 1 : connection.maxChunk;
        for (var i = 0; i < tail.length; i += step) {
          await connection.write(
            tail.sublist(i, i + step < tail.length ? i + step : tail.length),
          );
        }
      } on Object {
        // Au mieux : la liaison est peut-être déjà perdue.
      }
    }
    closePrint();
  }

  void closePrint() {
    if (!isClosed) emit(state.copyWith(print: () => null));
  }

  /// « Nouvelle série » : vide la série et revient à l'écran.
  void newSeries() => emit(state.copyWith(print: () => null, series: const []));

  @override
  Future<void> close() async {
    await _printing?.cancel();
    await _scan?.cancel();
    await _availability?.cancel();
    final connection = _connection;
    _connection = null;
    await connection?.close();
    return super.close();
  }
}
