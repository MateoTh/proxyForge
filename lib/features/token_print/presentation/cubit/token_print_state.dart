import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../domain/models/mono_bitmap.dart';
import '../../domain/models/print_event.dart';
import '../../domain/printer_family.dart';
import '../../domain/ports/printer_link.dart';
import '../../domain/models/token_art.dart';
import '../../domain/models/token_print_prefs.dart';

/// Recherche de jetons (FT-071) : `done` avec `[]` = aucun résultat.
enum TokenSearchStatus { idle, loading, done, failed }

enum TicketPreviewStatus { loading, ready, failed }

/// Aperçu d'un ticket (feuille de la rangée 4).
class TicketPreview extends Equatable {
  const TicketPreview({
    required this.art,
    this.quantity = 1,
    this.status = TicketPreviewStatus.loading,
    this.bitmap,
    this.png,
  });

  final TokenArt art;
  final int quantity;
  final TicketPreviewStatus status;
  final MonoBitmap? bitmap;
  final Uint8List? png;

  bool get ready => status == TicketPreviewStatus.ready && bitmap != null;

  TicketPreview copyWith({
    int? quantity,
    TicketPreviewStatus? status,
    MonoBitmap? bitmap,
    Uint8List? png,
  }) => TicketPreview(
    art: art,
    quantity: quantity ?? this.quantity,
    status: status ?? this.status,
    bitmap: bitmap ?? this.bitmap,
    png: png ?? this.png,
  );

  @override
  List<Object?> get props => [art, quantity, status, bitmap, png];
}

/// Un jeton de la série et son ticket composé.
class SeriesItem extends Equatable {
  const SeriesItem({
    required this.art,
    required this.quantity,
    required this.bitmap,
    required this.png,
  });

  final TokenArt art;
  final int quantity;
  final MonoBitmap bitmap;
  final Uint8List png;

  SeriesItem withQuantity(int quantity) =>
      SeriesItem(art: art, quantity: quantity, bitmap: bitmap, png: png);

  @override
  List<Object?> get props => [art, quantity, bitmap, png];
}

// --- Imprimante et impression (FT-072) ---------------------------------------

/// Feuille « Imprimante » (rangée 6).
enum PickerStatus {
  scanning,
  done,
  bluetoothOff,
  denied,

  /// Pas de Bluetooth (simulateur) : message « pas d'accès » sans bouton.
  unsupported,
  notFound,
}

class PrinterPickerState extends Equatable {
  const PrinterPickerState({
    required this.status,
    this.devices = const [],
    this.othersOpen = false,
  });

  final PickerStatus status;
  final List<PrinterDevice> devices;

  /// « Autres appareils » dépliés.
  final bool othersOpen;

  List<PrinterDevice> _of(PrinterFamily f) => [
    for (final d in devices)
      if (d.family == f) d,
  ];

  List<PrinterDevice> get compatible => _of(PrinterFamily.catGbMx);
  List<PrinterDevice> get unsupported => _of(PrinterFamily.unsupported);
  List<PrinterDevice> get others => _of(PrinterFamily.unknown);

  PrinterPickerState copyWith({
    PickerStatus? status,
    List<PrinterDevice>? devices,
    bool? othersOpen,
  }) => PrinterPickerState(
    status: status ?? this.status,
    devices: devices ?? this.devices,
    othersOpen: othersOpen ?? this.othersOpen,
  );

  @override
  List<Object?> get props => [status, devices, othersOpen];
}

/// Liaison avec l'imprimante associée.
enum PrinterLinkStatus { none, connecting, connected }

enum PrintRunStatus { running, paused, done, failed }

/// Un ticket à imprimer et sa place parmi les exemplaires de son jeton.
class PrintTicket extends Equatable {
  const PrintTicket({
    required this.art,
    required this.bitmap,
    required this.png,
    required this.copy,
    required this.copies,
  });

  final TokenArt art;
  final MonoBitmap bitmap;
  final Uint8List png;

  /// Exemplaire (1 à [copies]) de ce jeton.
  final int copy;
  final int copies;

  @override
  List<Object?> get props => [art, bitmap, png, copy, copies];
}

/// Impression en cours ou terminée (rangée 7).
class PrintRunState extends Equatable {
  const PrintRunState({
    required this.tickets,
    required this.status,
    required this.printerName,
    this.current = 0,
    this.fraction = 0,
    this.reason,
  });

  final List<PrintTicket> tickets;
  final PrintRunStatus status;
  final String printerName;

  /// Ticket en cours d'envoi (0-based) ; à l'échec, celui à reprendre.
  final int current;

  /// Avancement de l'envoi en cours, 0 à 1.
  final double fraction;
  final PrinterFailureReason? reason;

  int get total => tickets.length;
  PrintTicket get ticket => tickets[current.clamp(0, tickets.length - 1)];
  int get currentCopy => ticket.copy;
  int get currentCopies => ticket.copies;
  int get distinctTokens => {for (final t in tickets) t.art.key}.length;

  PrintRunState copyWith({
    PrintRunStatus? status,
    int? current,
    double? fraction,
    PrinterFailureReason? Function()? reason,
  }) => PrintRunState(
    tickets: tickets,
    status: status ?? this.status,
    printerName: printerName,
    current: current ?? this.current,
    fraction: fraction ?? this.fraction,
    reason: reason == null ? this.reason : reason(),
  );

  @override
  List<Object?> get props => [
    tickets,
    status,
    printerName,
    current,
    fraction,
    reason,
  ];
}

/// État de l'impression thermique de jetons : préférences (FT-070),
/// recherche, aperçu, série et bande (FT-071).
class TokenPrintState extends Equatable {
  const TokenPrintState({
    this.prefs = const TokenPrintPrefs(),
    this.prefsLoaded = false,
    this.query = '',
    this.searchStatus = TokenSearchStatus.idle,
    this.results = const [],
    this.preview,
    this.series = const [],
    this.stripOpen = false,
    this.stripPng,
    this.picker,
    this.linkStatus = PrinterLinkStatus.none,
    this.linkedName,
    this.print,
    this.printSettingsOpen = false,
  });

  final TokenPrintPrefs prefs;
  final bool prefsLoaded;

  /// Requête affichée (après `trim`), `''` sans recherche.
  final String query;
  final TokenSearchStatus searchStatus;
  final List<TokenArt> results;
  final TicketPreview? preview;
  final List<SeriesItem> series;
  final bool stripOpen;

  /// Bande empilée, `null` pendant son calcul.
  final Uint8List? stripPng;

  /// Feuille « Imprimante » ouverte (FT-072).
  final PrinterPickerState? picker;
  final PrinterLinkStatus linkStatus;

  /// Nom de l'imprimante liée (connectée ou en cours).
  final String? linkedName;
  final PrintRunState? print;
  final bool printSettingsOpen;

  /// Une recherche est affichée (résultats, chargement ou message).
  bool get isSearching => searchStatus != TokenSearchStatus.idle;

  /// Jetons distincts de la série.
  int get tokenCount => series.length;

  /// Tickets à imprimer (somme des quantités).
  int get ticketCount => series.fold(0, (n, s) => n + s.quantity);

  TokenPrintState copyWith({
    TokenPrintPrefs? prefs,
    bool? prefsLoaded,
    String? query,
    TokenSearchStatus? searchStatus,
    List<TokenArt>? results,
    TicketPreview? Function()? preview,
    List<SeriesItem>? series,
    bool? stripOpen,
    Uint8List? Function()? stripPng,
    PrinterPickerState? Function()? picker,
    PrinterLinkStatus? linkStatus,
    String? Function()? linkedName,
    PrintRunState? Function()? print,
    bool? printSettingsOpen,
  }) => TokenPrintState(
    prefs: prefs ?? this.prefs,
    prefsLoaded: prefsLoaded ?? this.prefsLoaded,
    query: query ?? this.query,
    searchStatus: searchStatus ?? this.searchStatus,
    results: results ?? this.results,
    preview: preview == null ? this.preview : preview(),
    series: series ?? this.series,
    stripOpen: stripOpen ?? this.stripOpen,
    stripPng: stripPng == null ? this.stripPng : stripPng(),
    picker: picker == null ? this.picker : picker(),
    linkStatus: linkStatus ?? this.linkStatus,
    linkedName: linkedName == null ? this.linkedName : linkedName(),
    print: print == null ? this.print : print(),
    printSettingsOpen: printSettingsOpen ?? this.printSettingsOpen,
  );

  @override
  List<Object?> get props => [
    prefs,
    prefsLoaded,
    query,
    searchStatus,
    results,
    preview,
    series,
    stripOpen,
    stripPng,
    picker,
    linkStatus,
    linkedName,
    print,
    printSettingsOpen,
  ];
}
