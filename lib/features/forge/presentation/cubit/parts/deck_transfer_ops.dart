part of '../forge_cubit.dart';

/// Deck complet en ZIP (FT-121) : export, import, conflits.
mixin _DeckTransferOps on _ForgeCubitBase {
  // ---------------------------------------------------------------------
  // FT-121 : deck complet en ZIP (export, import).

  /// Lecture en cours : un « Annuler » la rend caduque.
  int _importToken = 0;

  /// Dépôt ou choix d'un deck `.zip` à l'accueil (E5) : lecture, plan, puis
  /// conflits (E6) ou application et Aperçu. Rien n'est écrit avant que le
  /// deck soit entièrement vérifié et les conflits tranchés.
  @override
  Future<void> loadArchive({
    required String name,
    required Uint8List bytes,
  }) async {
    final codec = _deckCodec;
    final store = _designStore;
    if (codec == null) return;
    if (state.phase != ForgePhase.idle && state.phase != ForgePhase.failed) {
      return;
    }
    final token = ++_importToken;
    bool stale() => token != _importToken || isClosed;
    emit(_leavingFailure(state).copyWith(deckImport: DeckImportReading(name)));
    final DeckArchive archive;
    try {
      archive = await codec.decode(bytes, games: games.toSet());
    } on DeckArchiveException catch (e) {
      if (!stale()) {
        emit(
          state.copyWith(
            deckImport: DeckImportFailed(
              name,
              error: e.error,
              names: e.names,
              back: e.back,
            ),
          ),
        );
      }
      return;
    } on Object {
      if (!stale()) {
        emit(
          state.copyWith(
            deckImport: DeckImportFailed(name, error: DeckArchiveError.notZip),
          ),
        );
      }
      return;
    }
    if (stale()) return;
    if (store == null) {
      emit(state.copyWith(deckImport: DeckImportFailed(name)));
      return;
    }
    final library = DesignLibrary(await _loadDesigns());
    if (stale()) return;
    final plan = await planDeckImport(archive, library, store);
    if (stale()) return;
    if (plan.conflicts.isNotEmpty) {
      emit(
        state.copyWith(deckImport: DeckImportConflicts(name, plan, library)),
      );
      return;
    }
    await _applyImport(name, plan, const {}, library, store);
  }

  /// « Importer le deck » du dialogue de conflit.
  Future<void> resolveImport(
    Map<String, ConflictResolution> resolutions,
  ) async {
    final status = state.deckImport;
    final store = _designStore;
    if (status is! DeckImportConflicts || store == null) return;
    await _applyImport(
      status.fileName,
      status.plan,
      resolutions,
      status.library,
      store,
    );
  }

  Future<void> _applyImport(
    String name,
    DeckImportPlan plan,
    Map<String, ConflictResolution> resolutions,
    DesignLibrary library,
    DesignStore store,
  ) async {
    final DeckImportResult result;
    try {
      result = await applyDeckImport(plan, resolutions, library, store);
    } on Object {
      if (!isClosed) emit(state.copyWith(deckImport: DeckImportFailed(name)));
      return;
    }
    if (isClosed) return;
    final from = _game.id;
    // E5c : bascule sur le jeu du deck, retenue comme au sélecteur.
    selectGame(result.game);
    final switched = _game.id != from;
    loadFile(name: name, text: result.decklist);
    emit(state.copyWith(deckImport: null));
    await openPreview();
    if (isClosed || state.phase != ForgePhase.preview) return;
    emit(
      state.copyWith(
        importNotice: DeckImportNotice(
          added: result.added.length,
          replaced: result.replaced.length,
          switchedFrom: switched ? from : null,
          game: switched ? _game.id : null,
        ),
      ),
    );
  }

  /// « Annuler » de la lecture ou « Annuler l'import » du dialogue : rien
  /// n'est écrit.
  void cancelImport() {
    _importToken++;
    if (state.deckImport != null) emit(state.copyWith(deckImport: null));
  }

  void dismissImportNotice() {
    if (state.importNotice != null) emit(state.copyWith(importNotice: null));
  }

  /// Cartes de la decklist [text] (quantités), comme le résumé du run.
  int _cardCount(String text) =>
      _parser.parse(text).entries.fold(0, (sum, e) => sum + e.qty);

  /// « Exporter le deck (.zip) » (E1, E2) ; refusé si un design cité manque
  /// à Mes designs (E7d) ; fenêtre d'enregistrement annulée : rien.
  Future<void> exportDeck() async {
    final codec = _deckCodec;
    final saver = _deckSaver;
    final store = _designStore;
    final text = state.input.text;
    if (codec == null ||
        saver == null ||
        store == null ||
        text == null ||
        state.deckExport is DeckExportRunning) {
      return;
    }
    emit(state.copyWith(deckExport: const DeckExportRunning()));
    final library =
        state.preview?.designs ?? DesignLibrary(await _loadDesigns());
    try {
      final deck = await collectDeckArchive(
        decklist: text,
        game: _game.id,
        library: library,
        store: store,
        app: _appVersion,
        createdAt: _now(),
      );
      final bytes = await codec.encode(deck);
      final name = '${state.input.baseName}.$deckArchiveExtension';
      final path = await saver.save(
        name: name,
        bytes: bytes,
        mimeType: deckArchiveMimeType,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          deckExport: path == null
              ? null
              : DeckExportDone(
                  fileName: path.split(RegExp(r'[/\\]')).last,
                  path: path,
                  cards: _cardCount(text),
                  designs: deck.designs.length,
                  bytes: bytes.length,
                ),
        ),
      );
    } on DeckArchiveException catch (e) {
      if (!isClosed) {
        emit(state.copyWith(deckExport: DeckExportRefused(e.names)));
      }
    } on Object catch (e) {
      if (!isClosed) emit(state.copyWith(deckExport: DeckExportFailed('$e')));
    }
  }

  /// « Enregistrer / Télécharger la decklist (.txt) » : le texte que copie
  /// « Copier la decklist ».
  Future<void> saveDecklistText() async {
    final saver = _deckSaver;
    final text = state.input.text;
    if (saver == null || text == null) return;
    try {
      await saver.save(
        name: '${state.input.baseName}.txt',
        bytes: Uint8List.fromList(utf8.encode(text)),
        mimeType: 'text/plain',
      );
    } on Object catch (e) {
      if (!isClosed) emit(state.copyWith(deckExport: DeckExportFailed('$e')));
    }
  }

  /// « Retirer le design » de l'export refusé : les cartes de l'Aperçu
  /// gardent leur impression (comme « Garder CODE », FT-099), puis les
  /// suffixes restants sont retirés du texte.
  void removeMissingDesigns() {
    final refused = state.deckExport;
    if (refused is! DeckExportRefused) return;
    final keys = {for (final n in refused.names) DesignLibrary.normalize(n)};
    while (true) {
      final key = state.preview?.cards
          .where(
            (c) =>
                c.missingDesign != null &&
                keys.contains(DesignLibrary.normalize(c.missingDesign!)),
          )
          .firstOrNull
          ?.key;
      if (key == null) break;
      final before = state;
      keepPrinting(key);
      if (identical(before, state)) break;
    }
    var text = state.input.text ?? '';
    for (final n in refused.names) {
      text = rewriteDesignName(text, from: n);
    }
    emit(
      state.copyWith(
        input: text == (state.input.text ?? '')
            ? null
            : _inputWithText(state.input, text),
        deckExport: null,
      ),
    );
  }

  /// « Révéler dans le Finder » du ZIP exporté (desktop).
  Future<void> revealExport() async {
    final done = state.deckExport;
    if (done is DeckExportDone) await _fileRevealer.reveal(done.path);
  }

  void dismissExport() {
    if (state.deckExport != null) emit(state.copyWith(deckExport: null));
  }
}
