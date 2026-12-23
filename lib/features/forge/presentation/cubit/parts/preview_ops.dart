part of '../forge_cubit.dart';

/// Aperçu : ouverture, cartes, langue préférée, remplissage de la planche.
mixin _PreviewOps on _ForgeCubitBase {
  // --- Aperçu (FT-009) ----------------------------------------------------

  /// Parse et résout la decklist, puis affiche la grille. Le pipeline n'est
  /// pas lancé : l'Aperçu est une étape de revue, avant « Forger ».
  /// [tokens] (FT-048, mobile) : ouvre directement le sous-écran Jetons.
  @override
  Future<void> openPreview({bool tokens = false}) async {
    if (!state.canForge) return;
    final text = state.input.text!;
    final parsed = _parser.parse(text);
    if (parsed.entries.isEmpty) {
      emit(
        state.copyWith(
          phase: ForgePhase.failed,
          failure: NoCardRecognized(
            lineCount: parsed.entries.length + parsed.unrecognized.length,
          ),
          preview: null,
        ),
      );
      return;
    }
    final summary = RunSummary(
      lineCount: parsed.entries.length,
      cardCount: parsed.entries.fold(0, (sum, e) => sum + e.qty),
    );
    final uniqueKeys = parsed.entries.map((e) => e.key).toSet();
    emit(
      state.copyWith(
        phase: ForgePhase.preview,
        settingsOpen: false,
        failure: null,
        preview: PreviewState(
          summary: summary,
          loading: true,
          skeletonCount: uniqueKeys.length,
          tokensOpen: tokens,
          warnings: ForgeWarnings(unrecognized: parsed.unrecognized),
        ),
      ),
    );

    final ResolveResult result;
    try {
      result = await _cardResolver.resolve(parsed.entries);
    } on SourceError catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          phase: ForgePhase.failed,
          failure: _mapSourceError(e),
          preview: null,
        ),
      );
      return;
    }
    if (isClosed || state.phase != ForgePhase.preview) return;

    // Cartes d'abord ; les extras écrits dans la decklist (section
    // `// Jetons`, FT-021) sont des jetons cochés avec leur quantité, les
    // lignes paires (FT-023) fixent des dos et le mode recto-verso.
    final creators =
        _game.tokens?.detector.creators(result.resolved.values) ?? const {};
    // FT-077 : Mes designs, puis les lignes `[perso: <nom>]` liées ;
    // FT-113 : les jetons aussi.
    final library = DesignLibrary(await _loadDesigns());
    if (isClosed || state.phase != ForgePhase.preview) return;
    final section = _sectionTokens(
      parsed.entries,
      result,
      creators,
      library: library,
      showsMpc: _game.mpc != null,
    );
    _lastResolve = result;
    final preferred = state.settings.preferredLanguage;
    final ({List<PreviewCard> cards, List<LanguageFallback> fallbacks})? built;
    try {
      built = await _buildCards(
        parsed.entries,
        result,
        library: library,
        preferred: preferred,
      );
    } on SourceError catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          phase: ForgePhase.failed,
          failure: _mapSourceError(e),
          preview: null,
        ),
      );
      return;
    }
    if (built == null || isClosed || state.phase != ForgePhase.preview) {
      return;
    }
    final cards = built.cards;
    final preview = state.preview!.copyWith(
      preferredLanguage: preferred,
      languageFallbacks: built.fallbacks,
      fallbacksOpen: false,
      loading: false,
      cards: cards,
      originals: {
        for (final id in {for (final c in cards) c.groupId})
          id: PreviewState.compositionOf(cards.where((c) => c.groupId == id)),
      },
      undo: null,
      tokens: section.tokens,
      tokenPins: section.pins,
      tokenDuplex: parsed.hasTokenSection ? section.anyPair : true,
      // FT-114 AC-8 : un jeu sans jetons (Pokémon) n'en charge pas.
      tokensLoading: _game.hasTokens,
      warnings: state.preview!.warnings.copyWith(notFound: result.notFound),
      designs: library,
      crop: null,
      notice: null,
    );
    emit(state.copyWith(preview: _withFill(preview)));
    // FT-082 : « basse déf. » retiré au fil des réponses de Gatherer.
    unawaited(_checkCardScans());

    await _loadTokens(
      result,
      hasSection: parsed.hasTokenSection,
      creators: creators,
    );
  }

  /// Construction des cartes en cours : une plus récente rend les
  /// précédentes caduques (leur résultat et leur avancement sont ignorés).
  int _cardsBuild = 0;

  /// Cartes de l'Aperçu (hors jetons) : langue de chaque ligne (FT-079),
  /// puis designs liés (FT-077), puis groupes (FT-065). `null` : dépassée
  /// par une construction plus récente.
  Future<({List<PreviewCard> cards, List<LanguageFallback> fallbacks})?>
  _buildCards(
    List<DeckEntry> entries,
    ResolveResult result, {
    required DesignLibrary library,
    required CardLanguage preferred,
  }) async {
    final build = ++_cardsBuild;
    bool current() => build == _cardsBuild && !isClosed;
    // L'avancement affiché est celui de la construction la plus récente.
    final shown = state.preview;
    if (shown != null && shown.languageProgress != null) {
      emit(state.copyWith(preview: shown.copyWith(languageProgress: null)));
    }
    var bound = entries;
    var resolved = result.resolved;
    var fallbacks = const <LanguageFallback>[];
    final localizer = _languageLocalizer;
    final wanted = wantedLocalizations(entries, resolved, preferred: preferred);
    if (localizer != null && wanted.isNotEmpty) {
      // Une requête par impression × langue encore inconnue : l'avancement
      // s'affiche (« Français 34 / 83 ») ; la langue des lignes suffixées à
      // défaut.
      final language = preferred != CardLanguage.en
          ? preferred
          : wanted.first.$2;
      void progress(int done, int total) {
        final p = state.preview;
        if (!current() || p == null) return;
        emit(
          state.copyWith(
            preview: p.copyWith(
              languageProgress: LanguageProgress(
                language: language,
                done: done,
                total: total,
              ),
            ),
          ),
        );
      }

      try {
        final languages = await localizer.localize(
          entries,
          resolved,
          preferred: preferred,
          onProgress: progress,
          // FT-082 : Gatherer n'est demandé qu'en arrière-plan, une fois
          // l'Aperçu affiché (_checkCardScans) ; les vignettes restent Scryfall.
          withScans: false,
        );
        bound = languages.entries;
        resolved = languages.resolved;
        fallbacks = languages.fallbacks;
      } finally {
        final p = state.preview;
        if (current() && p != null && p.languageProgress != null) {
          emit(state.copyWith(preview: p.copyWith(languageProgress: null)));
        }
      }
      if (!current()) return null;
    }
    final designs = bindDesigns(bound, resolved, library);
    bound = designs.entries;
    resolved = designs.resolved;
    // FT-138 : après la langue et les designs, comme à la forge. Sans
    // catalogue, la ligne garde ses arts et montre son impression.
    final mpc = bindMpc(bound, resolved);
    bound = mpc.entries;
    resolved = mpc.resolved;
    if (_game.mpc != null) {
      fallbacks = visibleFallbacks(fallbacks, mpc, preferred: preferred);
    }
    final fallen = {for (final f in fallbacks) f.printKey};
    final cards = _groupCards(
      _previewCards(
        bound,
        ResolveResult(resolved: resolved, notFound: result.notFound),
        extras: false,
        library: library,
        fallen: fallen,
        preferred: preferred,
        showsMpc: _game.mpc != null,
      ),
    );
    return (cards: _sharpCards(cards), fallbacks: fallbacks);
  }

  /// FT-138 : la decklist a changé pendant une reconstruction partie de
  /// [text]. Son résultat montrerait un autre art que celui qui s'imprimera ;
  /// elle repart de la decklist courante.
  bool _movedOn(String text) => !isClosed && state.input.text != text;

  /// Reconstruit les cartes depuis la decklist courante (FT-079) : langue
  /// préférée changée, ou impression choisie pour un groupe non anglais. La
  /// carte ouverte reste ouverte (même carte, même impression si possible).
  @override
  Future<bool> _rebuildCards({
    required CardLanguage preferred,
    bool reresolve = false,
  }) async {
    final p = state.preview;
    final text = state.input.text;
    if (p == null || text == null || state.phase != ForgePhase.preview) {
      return false;
    }
    final parsed = _parser.parse(text);
    var result = _lastResolve;
    final before = _cardsBuild;
    try {
      // Une ligne écrite depuis (impression choisie, exemplaire à part) a une
      // clé que la dernière résolution ne connaît pas.
      final known = result?.resolved.keys.toSet() ?? const <CardKey>{};
      final missing = {...?result?.notFound.map((n) => n.name)};
      if (reresolve ||
          result == null ||
          parsed.entries.any(
            (e) =>
                e.back == null &&
                !known.contains(e.key) &&
                !missing.contains(e.name),
          )) {
        result = await _cardResolver.resolve(parsed.entries);
        // Une construction partie pendant la résolution prime.
        if (before != _cardsBuild) return false;
        _lastResolve = result;
        if (_movedOn(text)) {
          return await _rebuildCards(
            preferred: preferred,
            reresolve: reresolve,
          );
        }
      }
      final built = await _buildCards(
        parsed.entries,
        result,
        library: state.preview?.designs ?? p.designs,
        preferred: preferred,
      );
      if (built == null || isClosed || state.preview == null) return false;
      if (_movedOn(text)) {
        return await _rebuildCards(preferred: preferred, reresolve: reresolve);
      }
      final q = state.preview!;
      final was = q.openCard;
      CardKey? open;
      if (was != null) {
        final group = [
          for (final c in built.cards)
            if (c.groupId == was.groupId) c,
        ];
        open =
            (group.where((c) => CopyArt.of(c) == CopyArt.of(was)).firstOrNull ??
                    group
                        .where(
                          (c) =>
                              c.printKey == was.printKey &&
                              c.sides == was.sides,
                        )
                        .firstOrNull ??
                    group
                        .where((c) => c.printKey == was.printKey)
                        .firstOrNull ??
                    group.firstOrNull)
                ?.key;
      }
      emit(
        state.copyWith(
          preview: q.copyWith(
            cards: built.cards,
            languageFallbacks: built.fallbacks,
            preferredLanguage: preferred,
            open: open ?? (was == null ? null : q.open),
          ),
        ),
      );
      unawaited(_checkCardScans());
      return true;
    } on SourceError {
      return false;
    }
  }

  /// « Langue préférée » (FT-079) : enregistrée (EN-004) ; Aperçu ouvert,
  /// les lignes sans suffixe passent dans cette langue, **sans réécrire la
  /// decklist**, avec un résumé annulable.
  Future<void> setPreferredLanguage(CardLanguage language) async {
    final before = state.settings.preferredLanguage;
    if (language == before) return;
    _setSettings(state.settings.copyWith(preferredLanguage: language));
    final p = state.preview;
    if (p == null || p.loading || state.phase != ForgePhase.preview) return;
    final ok = await _rebuildCards(preferred: language);
    if (!ok || isClosed || state.preview == null) return;
    unawaited(_loadOpenLanguages());
    final q = state.preview!;
    if (language == CardLanguage.en) return;
    emit(
      state.copyWith(
        preview: q.copyWith(
          undo: PreviewUndo(
            kind: PreviewUndoKind.languageApplied,
            name: strings.cardLanguageLabel(language),
            qty: q.cards.where((c) => c.lang == language).length,
            code: '',
            fallbacks: q.fallbackCount,
            language: language,
            previousLanguage: before,
            previousText: state.input.text ?? '',
            previous: p.copyWith(undo: null),
          ),
        ),
      ),
    );
  }

  /// « Voir » : la liste des cartes restées en anglais.
  void showFallbacks() {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(fallbacksOpen: !p.fallbacksOpen)));
    if (p.fallbacksOpen) return;
    // FT-080 : « · MID 122 existe en français. » pour chaque carte.
    for (final c in p.cards) {
      final oracle = c.identity;
      if (!c.fallback || oracle == null) continue;
      unawaited(
        _loadLanguagePrintings(oracle, c.explicitLang ?? p.preferredLanguage),
      );
    }
  }

  /// Conseil de remplissage (FT-017, seulement s'il reste des places) et
  /// remplissage du pied (FT-134, 0 compris).
  @override
  PreviewState _withFill(PreviewState p, [ForgeSettings? settings]) {
    final fill = _fillFromPreview(p, settings ?? state.settings);
    return p.copyWith(
      fill: fill,
      warnings: p.warnings.copyWith(
        sheetFill: fill != null && fill.free > 0 ? fill : null,
      ),
    );
  }

  /// Remplissage (FT-017) : le plan d'impression des cartes et des jetons
  /// cochés, avec des chemins d'image factices (seule la présence des faces
  /// compte). FT-134 : rendu même quand la dernière feuille est pleine.
  SheetFill? _fillFromPreview(PreviewState p, ForgeSettings settings) {
    final entries = <DeckEntry>[];
    final resolved = <CardKey, ResolvedCard>{};
    final images = <(CardKey, FaceSide), String>{};
    DeckEntry entryOf(PreviewCard c, int qty, {CardRef? back}) => DeckEntry(
      qty: qty,
      name: c.name,
      setCode: c.set.isEmpty ? null : c.set,
      number: c.number.isEmpty ? null : c.number,
      back: back,
      sides: c.sides,
    );
    void register(PreviewCard c) {
      final key = entryOf(c, 1).key;
      final sides = [FaceSide.front, if (c.dfc) FaceSide.back];
      resolved[key] = ResolvedCard(
        key: key,
        name: c.name,
        faces: [
          for (final side in sides)
            CardFace(side: side, imageUrl: Uri.parse('preview:${side.name}')),
        ],
      );
      for (final side in sides) {
        images[(key, side)] = 'preview';
      }
    }

    void add(PreviewCard c, int qty, {PreviewCard? back}) {
      final ref = back == null
          ? null
          : CardRef(
              name: back.name,
              setCode: back.set.isEmpty ? null : back.set,
              number: back.number.isEmpty ? null : back.number,
            );
      entries.add(entryOf(c, qty, back: ref));
      register(c);
      if (back != null) register(back);
    }

    for (final c in p.cards) {
      add(c, c.qty);
    }
    // FT-024 : une paire de jetons est une carte à deux faces.
    for (final pairing in p.tokenPairings) {
      add(
        p.cardFor(pairing.front)!,
        pairing.qty,
        back: pairing.back == null ? null : p.cardFor(pairing.back!),
      );
    }
    final fill = PrintPlanner(format: _game.format)
        .plan(
          entries: entries,
          resolved: resolved,
          images: images,
          settings: settings.print,
        )
        .fill;
    return fill;
  }

  /// « Retour » : Repos, avec le texte (réécrit ou non) conservé.
  @override
  void closePreview() {
    emit(
      state.copyWith(
        phase: ForgePhase.idle,
        preview: null,
        importNotice: null,
        deckExport: null,
      ),
    );
  }

  // --- Jetons mobile (FT-048) ------------------------------------------------

  /// Sous-écran Jetons de l'Aperçu ; no-op hors `preview`.
  void openTokens() => _setTokensOpen(true);

  void closeTokens() => _setTokensOpen(false);

  void _setTokensOpen(bool open) {
    final p = state.preview;
    if (p == null || state.phase != ForgePhase.preview) return;
    emit(state.copyWith(preview: p.copyWith(tokensOpen: open)));
  }

  /// Ouvre le panneau d'impressions d'une carte ; charge le catalogue à la
  /// demande (anglais d'abord), une fois par `oracle_id` et par session.
  @override
  Future<void> openCard(CardKey key) => _openGroup(key);
}

/// Une tuile par carte unique résolue, dans l'ordre de première apparition,
/// quantités fusionnées ; [extras] choisit les jetons / emblèmes / donjons
/// (FT-022) ou les cartes.
List<PreviewCard> _previewCards(
  List<DeckEntry> entries,
  ResolveResult result, {
  required bool extras,
  DesignLibrary library = const DesignLibrary([]),
  Set<CardKey> fallen = const {},
  CardLanguage preferred = CardLanguage.en,
  bool showsMpc = true,
}) {
  // FT-139 (Q8) : les mêmes côtés à imprimer, sinon un groupe à part.
  final quantities = <(CardKey, TwoSidedPrint?), int>{};
  final firstEntry = <(CardKey, TwoSidedPrint?), DeckEntry>{};
  for (final e in entries) {
    final line = (e.key, sidesOf(e, result.resolved[e.key]));
    quantities.update(line, (q) => q + e.qty, ifAbsent: () => e.qty);
    firstEntry.putIfAbsent(line, () => e);
  }
  return [
    for (final MapEntry(key: line, value: qty) in quantities.entries)
      if (result.resolved[line.$1] case final card?)
        if (card.kind.isExtra == extras)
          _previewCard(
            firstEntry[line]!,
            card,
            qty,
            print:
                result.resolved[switch (firstEntry[line]!) {
                  final e when e.mpcBound => e.languageKey,
                  final e => e.printKey,
                }],
            library: library,
            fallen: fallen,
            preferred: preferred,
            sides: line.$2,
            showsMpc: showsMpc,
          ),
  ];
}

/// FT-065 : les lignes d'une même carte (même `oracle_id`) deviennent ses
/// groupes, côte à côte à la place de la première ; deux lignes de la même
/// impression, un seul groupe.
List<PreviewCard> _groupCards(List<PreviewCard> cards) {
  final byId = <String, List<PreviewCard>>{};
  for (final c in cards) {
    final groups = byId.putIfAbsent(c.groupId, () => []);
    final i = groups.indexWhere((g) => g.key == c.key);
    if (i < 0) {
      groups.add(c);
    } else {
      groups[i] = groups[i].mergedWith(c);
    }
  }
  return [for (final groups in byId.values) ...groups];
}

/// [showsMpc] faux : le jeu n'a pas le catalogue MPC (FT-138) ; une ligne qui
/// en porte un art montre son impression, et le garde.
PreviewCard _previewCard(
  DeckEntry entry,
  ResolvedCard card,
  int qty, {
  ResolvedCard? print,
  DesignLibrary library = const DesignLibrary([]),
  Set<CardKey> fallen = const {},
  CardLanguage preferred = CardLanguage.en,
  TwoSidedPrint? sides,
  bool showsMpc = true,
}) {
  final hidesMpc = entry.mpcBound && !showsMpc;
  if (hidesMpc) card = print!;
  // FT-079 : langue imprimée, choisie, ou repli anglais.
  final lang = CardLanguage.fromCode(card.lang) ?? CardLanguage.en;
  final wanted = effectiveLanguage(entry, preferred);
  final fallback =
      entry.resolvedLang == null &&
      wanted != CardLanguage.en &&
      fallen.contains(entry.printKey);
  final set = card.set ?? entry.setCode ?? '';
  final number = card.number ?? entry.number ?? '';
  final printingKey = set.isNotEmpty && number.isNotEmpty
      ? (lang == CardLanguage.en
            ? CardKey('${set.toLowerCase()}-$number')
            : CardKey('${set.toLowerCase()}-$number~${lang.code}'))
      : entry.key;
  // FT-077 : une ligne liée à un design est son propre groupe `perso-<id>`.
  if (entry.designId case final id?) {
    final design = library.byId(id)!;
    return PreviewCard(
      key: PreviewCard.keyFor(entry.key, sides),
      decklistKey: printingKey,
      originalKey: entry.key,
      name: card.name,
      set: set,
      number: number,
      qty: qty,
      dfc: card.faces.length > 1,
      thumbnailUrl: card.thumbnailUrl,
      backThumbnailUrl: card.backThumbnailUrl,
      identity: card.identity,
      design: design,
      keptMpc: entry.mpc == null && entry.mpcBack == null
          ? null
          : (front: entry.mpc, back: entry.mpcBack),
      printThumbnailUrl: print?.thumbnailUrl,
      printBackThumbnailUrl: print?.backThumbnailUrl,
      explicitLang: entry.lang,
      // FT-084 : faces du design, faces Scryfall pour « Revenir ».
      large: [
        for (final f in card.faces)
          f.side == FaceSide.back && design.backPath == null
              ? f
              : CardFace(
                  side: f.side,
                  imageUrl: f.imageUrl,
                  source: CardFace.design,
                ),
      ],
      printLarge: print?.faces ?? const [],
      details: (print ?? card).details,
      sides: sides,
    );
  }
  // FT-138 : une ligne liée à un art MPC est son propre groupe ; ses faces
  // restées à l'impression en gardent les images.
  final mpc = entry.mpcBound && showsMpc ? entry.mpc : null;
  final mpcBack = entry.mpcBound && showsMpc ? entry.mpcBack : null;
  final key = entry.mpcBound
      ? mpcKey(printingKey, entry.mpc, entry.mpcBack)
      : printingKey;
  return PreviewCard(
    key: PreviewCard.keyFor(key, sides),
    decklistKey: entry.printKey,
    originalKey: key,
    name: card.name,
    set: set,
    number: number,
    qty: qty,
    dfc: card.faces.length > 1,
    thumbnailUrl: card.thumbnailUrl,
    backThumbnailUrl: card.backThumbnailUrl,
    identity: card.identity,
    unknownFrame: card.illustration == null && mpc == null,
    missingDesign: entry.design,
    mpc: mpc,
    mpcBack: mpcBack,
    keptMpc: hidesMpc ? (front: entry.mpc, back: entry.mpcBack) : null,
    printThumbnailUrl: entry.mpcBound ? print?.thumbnailUrl : null,
    printBackThumbnailUrl: entry.mpcBound ? print?.backThumbnailUrl : null,
    lang: lang,
    explicitLang: entry.lang,
    fallback: fallback && !isFullyMpc(card),
    lowRes: card.lowRes && mpc == null,
    printedName: card.printedName,
    large: [
      for (final f in card.faces)
        switch (f.side == FaceSide.front ? mpc : mpcBack) {
          // La vignette de 800 px, pas l'image pleine (Q8).
          final art? => CardFace(
            side: f.side,
            imageUrl: art.largeUrl,
            source: CardFace.mpc,
          ),
          null => f,
        },
    ],
    printLarge: entry.mpcBound ? print?.faces : null,
    details: card.details,
    sides: sides,
  );
}
