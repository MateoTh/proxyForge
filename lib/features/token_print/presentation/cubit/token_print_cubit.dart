import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../forge/domain/models/scryfall_error.dart';
import '../../domain/models/token_art.dart';
import '../../domain/ports/art_fetcher.dart';
import '../../domain/ports/ticket_composer.dart';
import '../../domain/ports/token_print_prefs_store.dart';
import '../../domain/ticket_series.dart';
import '../../domain/token_search.dart';
import 'token_print_state.dart';

/// Cubit de l'impression thermique de jetons (mobile) : préférences
/// (FT-070), recherche, aperçu, série et bande (FT-071).
class TokenPrintCubit extends Cubit<TokenPrintState> {
  TokenPrintCubit({
    required this.prefsStore,
    required this.tokenSearch,
    required this.fetcher,
    required this.composer,
  }) : super(const TokenPrintState());

  final TokenPrintPrefsStore prefsStore;
  final TokenSearch tokenSearch;
  final ArtFetcher fetcher;
  final TicketComposer composer;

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

  /// Retour système : ferme l'aperçu, puis la bande, puis la recherche ;
  /// `false` s'il n'y avait rien à fermer (→ Accueil).
  bool back() {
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
}
