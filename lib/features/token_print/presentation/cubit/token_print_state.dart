import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../domain/models/mono_bitmap.dart';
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
  ];
}
