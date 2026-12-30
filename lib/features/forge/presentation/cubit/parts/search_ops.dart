part of '../forge_cubit.dart';

/// La recherche d'une carte à l'accueil (FT-140) : ce qui est tapé, la
/// question à la source du jeu, et l'ajout à la decklist.
mixin _SearchOps on _ForgeCubitBase {
  static const Duration _searchDelay = Duration(milliseconds: 250);
  static const int _searchMinLength = 2;

  Timer? _searchTimer;

  /// La question en vol, une seule à la fois ; `null` : aucune.
  Object? _searchRun;

  /// La dernière question à laquelle les cartes de l'état répondent.
  (String, CardLanguage)? _searchAnswered;

  CardLanguage get _searchLanguage => state.settings.preferredLanguage;

  bool get _atHome =>
      state.phase == ForgePhase.idle || state.phase == ForgePhase.failed;

  /// Le champ est touché : la source se prépare (AC-4), et la liste d'un
  /// texte resté là se rouvre.
  void openCardSearch() {
    final search = _game.search;
    if (search == null || !_atHome) return;
    // Un échec se dira à la recherche.
    unawaited(
      search.prepare(language: _searchLanguage).then((_) {}, onError: (_) {}),
    );
    if (state.cardSearch.query.isNotEmpty) searchCards(state.cardSearch.query);
  }

  /// Échap ou un clic dehors : le texte reste.
  void closeCardSearch() {
    if (!state.cardSearch.open) return;
    emit(state.copyWith(cardSearch: state.cardSearch.copyWith(open: false)));
  }

  /// Chaque frappe dans le champ. La question part 250 ms après la dernière.
  void searchCards(String query) {
    if (_game.search == null || !_atHome) return;
    _searchTimer?.cancel();
    final wanted = foldName(query);
    if (wanted.length < _searchMinLength) {
      emit(state.copyWith(cardSearch: CardSearchState(query: query)));
      return;
    }
    final now = state.cardSearch;
    if (now.status == CardSearchStatus.ready &&
        _searchAnswered == (wanted, _searchLanguage)) {
      emit(state.copyWith(cardSearch: now.copyWith(query: query, open: true)));
      return;
    }
    _loadSearch(query);
    _searchTimer = Timer(_searchDelay, _askSearch);
  }

  /// « Réessayer » : sans attente.
  void retryCardSearch() {
    if (state.cardSearch.status != CardSearchStatus.failed) return;
    _loadSearch(state.cardSearch.query);
    _askSearch();
  }

  void _loadSearch(String query) => emit(
    state.copyWith(
      cardSearch: CardSearchState(
        query: query,
        open: true,
        status: CardSearchStatus.loading,
      ),
    ),
  );

  Future<void> _askSearch() async {
    final search = _game.search;
    // Une question en vol : la suivante part à son retour.
    if (search == null || _searchRun != null || isClosed) return;
    final run = _searchRun = Object();
    final query = state.cardSearch.query;
    final asked = (foldName(query), _searchLanguage);
    List<CardSuggestion>? cards;
    try {
      cards = await search.search(query, language: asked.$2);
    } on Object {
      cards = null;
    }
    // Le jeu a changé : la réponse n'est plus la sienne.
    if (isClosed || !identical(_searchRun, run)) return;
    _searchRun = null;
    final now = state.cardSearch;
    if (now.status != CardSearchStatus.loading) return;
    if ((foldName(now.query), _searchLanguage) != asked) {
      if (!(_searchTimer?.isActive ?? false)) unawaited(_askSearch());
      return;
    }
    _searchAnswered = cards == null ? null : asked;
    emit(
      state.copyWith(
        cardSearch: now.copyWith(
          status: cards == null
              ? CardSearchStatus.failed
              : CardSearchStatus.ready,
          cards: [
            ...?cards
                ?.where((c) => readsBack(c.name, _parser))
                .take(CardSearchState.limit),
          ],
        ),
      ),
    );
  }

  /// L'image grande d'une carte dont la réponse ne la donne pas (AC-18) ;
  /// `null` : aucune.
  Future<Uri?> cardSearchImage(CardSuggestion card) async =>
      switch (_game.search) {
        final LateCardImages source => source.imageOf(card),
        _ => null,
      };

  /// Une autre source, ou l'accueil quitté : plus rien en attente.
  @override
  void _forgetSearch() {
    _searchTimer?.cancel();
    _searchRun = null;
    _searchAnswered = null;
  }

  /// La carte choisie dans la liste (AC-8, AC-9) : une ligne ou un
  /// exemplaire de plus ; le champ se vide.
  void addCard(CardSuggestion card) {
    if (!_atHome) return;
    final previous = state.input;
    final addition = addToDeck(previous.text ?? '', card, parser: _parser);
    _searchTimer?.cancel();
    emit(
      _leavingFailure(
        state.copyWith(
          input: _inputWithText(previous, addition.text),
          cardSearch: const CardSearchState(),
          cardAdded: CardAdded(
            name: card.name,
            added: addition.added,
            copies: addition.copies,
            start: addition.start,
            end: addition.end,
            previous: previous,
          ),
        ),
      ),
    );
  }

  /// « Annuler » (AC-10) : la decklist d'avant, octet pour octet.
  void undoCardAdded() {
    final added = state.cardAdded;
    if (added == null) return;
    emit(state.copyWith(input: added.previous, cardAdded: null));
  }

  /// Le message est resté six secondes : la ligne s'éteint avec lui.
  void dismissCardAdded() {
    if (state.cardAdded != null) emit(state.copyWith(cardAdded: null));
  }
}
