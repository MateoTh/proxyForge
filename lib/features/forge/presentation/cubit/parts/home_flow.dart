part of '../forge_cubit.dart';

/// Accueil : démarrage, jeu, decklist saisie ou déposée, retours à l'accueil.
mixin _HomeFlow on _ForgeCubitBase {
  /// Le sélecteur de l'accueil (FT-114), au Repos ou en Erreur seulement : le
  /// texte collé est gardé, l'erreur refermée, le choix enregistré avec les
  /// réglages.
  @override
  void selectGame(GameId id) {
    if (state.phase != ForgePhase.idle && state.phase != ForgePhase.failed) {
      return;
    }
    if (id == _game.id || !_switchTo(id)) return;
    // FT-118 : le nouveau jeu lit le texte gardé (un `.ydk` déposé en Magic
    // est converti en passant à Yu-Gi-Oh!).
    final text = state.input.text;
    final read = text == null ? null : _normalized(text);
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        failure: null,
        preview: null,
        input: read == text ? null : _inputWithText(state.input, read!),
        settings: state.settings.copyWith(game: id),
      ),
    );
    unawaited(_refreshOfficialBack());
  }

  /// FT-114 AC-9 : le dos « Officiel » choisi suit le jeu.
  Future<void> _refreshOfficialBack() async {
    if (state.settings.print.backPreset != BackPreset.classic) return;
    final game = _game.id;
    // EN-007 : pas de dos Officiel dans ce jeu ; le choix reste, sans image,
    // et revient avec un jeu qui en a un.
    if (!BackPreset.classic.availableFor(game)) {
      _setPrint(state.settings.print.copyWith(backImagePath: null));
      return;
    }
    final String path;
    try {
      path = await _backImageStore.materialize(BackPreset.classic, game: game);
    } on Object {
      return;
    }
    if (isClosed ||
        _game.id != game ||
        state.settings.print.backPreset != BackPreset.classic) {
      return;
    }
    _setPrint(state.settings.print.copyWith(backImagePath: path));
  }

  /// « Compris » de la bulle « Nouveau : Pokémon » (FT-114, une seule fois).
  void dismissGameIntro() => emit(
    state.copyWith(settings: state.settings.copyWith(gameIntroSeen: true)),
  );

  /// Détection du moteur d'upscale + état du cache.
  Future<void> start() async {
    // EN-004 : les réglages du lancement précédent, avant le moteur (le
    // modèle enregistré est validé contre lui).
    final saved = await _loadSettings();
    if (isClosed) return;
    if (saved != null) emit(state.copyWith(settings: saved));
    // FT-114 : le jeu enregistré, s'il est dans cette build ; sinon le jeu
    // construit (Magic).
    if (!_switchTo(state.settings.game)) {
      emit(state.copyWith(settings: state.settings.copyWith(game: _game.id)));
    }
    final engine = await _engineLocator.detect();
    final cache = await _cacheInspector.stats();
    if (isClosed) return;
    emit(
      state.copyWith(
        engine: engine,
        cache: cache,
        settings: state.settings.copyWith(model: _defaultModel(engine)),
      ),
    );
  }

  Future<ForgeSettings?> _loadSettings() async {
    final store = _settingsStore;
    if (store == null) return null;
    final ForgeSettings? loaded;
    try {
      loaded = await store.load(initial: state.settings);
    } on Object {
      return null;
    }
    if (loaded == null) return null;
    var saved = loaded;
    // Un dos intégré est recopié : le cache a pu être vidé entre-temps.
    if (saved.print.backPreset case final preset?) {
      try {
        final game = _games?.available.contains(saved.game) ?? false
            ? saved.game
            : _game.id;
        final path = preset.availableFor(game)
            ? await _backImageStore.materialize(preset, game: game)
            : null;
        saved = saved.copyWith(
          print: saved.print.copyWith(backImagePath: path),
        );
      } on Object {
        saved = saved.copyWith(
          print: saved.print.copyWith(backImagePath: null, backPreset: null),
        );
      }
    }
    return saved;
  }

  String? _defaultModel(EngineStatus status) {
    if (status is! EngineReady) return null;
    final current = state.settings.model;
    if (current != null && status.models.contains(current)) return current;
    for (final preferred in const [_preferredModel]) {
      if (status.models.contains(preferred)) return preferred;
    }
    return status.models.firstOrNull;
  }

  // --- Saisie -------------------------------------------------------------

  /// FT-105 (retour de Matéo) : image de la première impression de chaque
  /// nom, celle que l'Aperçu prend pour une ligne sans extension. Un nom
  /// introuvable ou un échec réseau ne donne rien.
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async {
    final entries = [for (final n in names) DeckEntry(qty: 1, name: n)];
    if (entries.isEmpty) return const {};
    try {
      final result = await _cardResolver.resolve(entries);
      return {
        for (final e in entries) e.name: ?result.resolved[e.key]?.thumbnailUrl,
      };
    } on Object {
      return const {};
    }
  }

  /// Toucher la decklist après une erreur la referme (FIX FT-112) : retour
  /// au Repos, « Changer les artworks » revient. Sans cela, la carte
  /// d'erreur restait et « Modifier la decklist » ne faisait que placer le
  /// curseur.
  void pasteText(String text) {
    text = _normalized(text);
    emit(
      _leavingFailure(
        state.copyWith(
          input: text.trim().isEmpty
              ? const NoDecklist()
              : PastedDecklist(text),
        ),
      ),
    );
  }

  @override
  void loadFile({required String name, required String text}) {
    // FT-118 : un fichier déposé garde son BOM ; il n'est pas du texte.
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    emit(
      _leavingFailure(
        state.copyWith(
          input: FileDecklist(name: name, text: _normalized(text)),
        ),
      ),
    );
  }

  /// FT-118 : le texte tel que le jeu courant le lit. Un jeu dont le parseur
  /// est aussi un [DeckNormalizer] convertit ses fichiers de deck (`.ydk`,
  /// `ydke://`) en lignes ; les autres ne touchent à rien.
  String _normalized(String text) => switch (_parser) {
    final DeckNormalizer normalizer => normalizer.normalize(text),
    _ => text,
  };

  /// « Modifier la decklist » de la carte d'erreur (FIX FT-112) : retour au
  /// Repos. Après « Aucune carte reconnue » (decklist d'un autre jeu,
  /// texte sans carte), le champ est vidé ; après une autre erreur, la
  /// decklist est gardée.
  void editAfterFailure() {
    if (state.phase != ForgePhase.failed) return;
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        failure: null,
        input: state.failure is NoCardRecognized ? const NoDecklist() : null,
      ),
    );
  }

  /// FT-121 : [archives] (desktop, web large) accepte aussi un deck `.zip`.
  Future<void> pickFile({bool archives = false}) async {
    final picked = archives
        ? await _decklistPicker.pick(archives: true)
        : await _decklistPicker.pick();
    if (picked == null || isClosed) return;
    if (picked.archive case final bytes?) {
      return loadArchive(name: picked.name, bytes: bytes);
    }
    loadFile(name: picked.name, text: picked.text);
  }

  void newDecklist() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        input: const NoDecklist(),
        summary: null,
        steps: const [],
        outcome: null,
        warnings: const ForgeWarnings(),
        failure: null,
        changedArtworks: 0,
        run: const RunProgress(),
        deckExport: null,
        importNotice: null,
      ),
    );
  }

  /// FT-097 : « Modifier la decklist » à Terminé, retour au Repos avec la
  /// decklist.
  void editDecklist() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        summary: null,
        steps: const [],
        outcome: null,
        warnings: const ForgeWarnings(),
        failure: null,
        changedArtworks: 0,
        run: const RunProgress(),
      ),
    );
  }

  /// FT-129 : le logo de la barre — Réglages fermés, puis le geste de
  /// l'écran : « Retour » en Aperçu, « Modifier la decklist » à Terminé.
  /// Sans effet hors de [ForgeState.canGoHome].
  void goHome() {
    if (!state.canGoHome) return;
    if (state.settingsOpen) emit(state.copyWith(settingsOpen: false));
    if (state.phase == ForgePhase.preview) {
      closePreview();
    } else {
      editDecklist();
    }
  }
}

/// FT-121 : une erreur d'import se referme aussi.
ForgeState _leavingFailure(ForgeState s) {
  final t = s.deckImport is DeckImportFailed ? s.copyWith(deckImport: null) : s;
  return t.phase == ForgePhase.failed
      ? t.copyWith(phase: ForgePhase.idle, failure: null)
      : t;
}

DecklistInput _inputWithText(DecklistInput input, String text) =>
    switch (input) {
      FileDecklist(:final name) => FileDecklist(name: name, text: text),
      PastedDecklist() || NoDecklist() => PastedDecklist(text),
    };
