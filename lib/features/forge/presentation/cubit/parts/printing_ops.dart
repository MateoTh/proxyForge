part of '../forge_cubit.dart';

/// Carte ouverte : impressions, langues et images Gatherer.
mixin _PrintingOps on _ForgeCubitBase {
  /// Ouvre le groupe [key] ; [copy] : l'exemplaire ouvert (FT-122), dont le
  /// message « Annuler » survit à la navigation dans la même carte.
  @override
  Future<void> _openGroup(
    CardKey key, {
    CopyRef? copy,
    bool keepUndo = false,
  }) async {
    final preview = state.preview;
    if (preview == null) return;
    final card = preview.cardFor(key);
    final oracle = card?.identity;
    if (card == null || oracle == null) return;
    // FT-124 : les filtres suivent les exemplaires d'une même carte.
    final filters =
        preview.open != null && preview.openCard?.groupId == card.groupId
        ? preview.filters
        : ArtFilters.none;
    if (preview.catalogs.containsKey(oracle)) {
      emit(
        state.copyWith(
          preview: preview.copyWith(
            open: key,
            openCopy: copy,
            printings: PrintingsLoad.ready,
            backPicker: null,
            undo: keepUndo ? preview.undo : null,
            filters: filters,
          ),
        ),
      );
      await _loadOpenLanguages();
      return;
    }
    emit(
      state.copyWith(
        preview: preview.copyWith(
          open: key,
          openCopy: copy,
          printings: PrintingsLoad.loading,
          backPicker: null,
          undo: keepUndo ? preview.undo : null,
          filters: filters,
        ),
      ),
    );
    await Future.wait([_loadPrintings(oracle), _loadOpenLanguages()]);
  }

  // --- Images Gatherer dans l'Aperçu (FT-082) -------------------------------

  /// Impressions de la bande vérifiées sur Gatherer à l'ouverture d'une carte.
  static const int _bandScans = 30;

  /// Impressions × langues en cours de vérification.
  final Set<String> _scanLoads = {};

  /// [cards] sans « basse déf. » quand leur impression × langue est connue
  /// nette : une reconstruction ne fait pas clignoter le repère.
  @override
  List<PreviewCard> _sharpCards(List<PreviewCard> cards) {
    final p = state.preview;
    if (p == null || p.sharp.isEmpty) return cards;
    return _sharpIn(p, cards);
  }

  /// Cartes de l'Aperçu hors anglais en basse définition (hors designs et
  /// replis).
  @override
  Future<void> _checkCardScans() {
    final p = state.preview;
    if (p == null) return Future.value();
    return _checkScans([
      for (final c in p.cards)
        if (c.design == null && !c.fallback)
          (
            set: c.set,
            number: c.number,
            lang: c.lang.code,
            name: c.name,
            printedName: c.printedName,
            twoSided: c.dfc,
            lowRes: c.lowRes,
          ),
    ]);
  }

  /// Demande à Gatherer, en arrière-plan, les impressions × langues hors
  /// anglais en basse définition ; une image trouvée retire leur « basse
  /// déf. » (tuiles, menu Langue, bande). Rien ne bloque l'Aperçu ; une
  /// erreur laisse le repère.
  Future<void> _checkScans(Iterable<_ScanAsk> asks) async {
    final scans = _game.scans;
    if (scans == null) return;
    await Future.wait([
      for (final a in asks)
        if (a.lowRes && a.lang != CardLanguage.en.code) _checkScan(scans, a),
    ]);
  }

  Future<void> _checkScan(ScanSource scans, _ScanAsk a) async {
    final language = CardLanguage.fromCode(a.lang);
    if (language == null) return;
    final key = PreviewState.sharpKey(a.set, a.number, a.lang);
    if (state.preview?.sharp.contains(key) != false) return;
    if (!_scanLoads.add(key)) return;
    try {
      final scan = await scans.scan(
        set: a.set.toLowerCase(),
        number: a.number,
        language: language,
        name: a.name,
        printedName: a.printedName,
        twoSided: a.twoSided,
      );
      if (scan == null || (a.twoSided && scan.back == null)) return;
      final q = state.preview;
      if (isClosed || q == null) return;
      final next = q.copyWith(
        sharp: {...q.sharp, key},
        scans: {...q.scans, key: scan},
      );
      emit(
        state.copyWith(
          preview: next.copyWith(cards: _sharpIn(next, next.cards)),
        ),
      );
    } on Object {
      // Le repère reste ; on retentera à la prochaine construction.
    } finally {
      _scanLoads.remove(key);
    }
  }

  // --- Langue par carte (FT-080) -------------------------------------------

  /// Recherches en vol (langues d'une impression, impressions d'une langue).
  final Set<String> _languageLoads = {};

  /// Charge, pour le groupe ouvert, les langues de son impression (menu,
  /// « seule langue ») et, hors anglais, les impressions de la carte dans sa
  /// langue (repères de bande, autre impression). Une fois par session.
  @override
  Future<void> _loadOpenLanguages() async {
    final p = state.preview;
    final card = p?.openCard;
    final lang = p?.openLanguage;
    if (p == null || card == null || lang == null) return;
    final oracle = card.identity;
    await Future.wait([
      _loadPrintLanguages(card.set, card.number),
      if (oracle != null && lang != CardLanguage.en)
        _loadLanguagePrintings(oracle, lang),
    ]);
  }

  Future<void> _loadPrintLanguages(String set, String number) async {
    final key = CardKey('$set-$number');
    if (state.preview?.printLanguages.containsKey(key) != false) return;
    if (!_languageLoads.add('print/$key')) return;
    try {
      final printings = await _printingsGateway.printLanguages(set, number);
      final q = state.preview;
      if (isClosed || q == null) return;
      emit(
        state.copyWith(
          preview: q.copyWith(
            printLanguages: {
              ...q.printLanguages,
              key: printLanguagesOf(printings),
            },
            printLanguagesFailed: {...q.printLanguagesFailed}..remove(key),
          ),
        ),
      );
      unawaited(_checkScans(printings.map(_askOf)));
    } on SourceError {
      final q = state.preview;
      if (isClosed || q == null) return;
      emit(
        state.copyWith(
          preview: q.copyWith(
            printLanguagesFailed: {...q.printLanguagesFailed, key},
          ),
        ),
      );
    } finally {
      _languageLoads.remove('print/$key');
    }
  }

  @override
  Future<void> _loadLanguagePrintings(
    String oracle,
    CardLanguage language,
  ) async {
    final key = PreviewState.languageKey(oracle, language);
    if (state.preview?.languagePrintings.containsKey(key) != false) return;
    if (!_languageLoads.add('lang/$key')) return;
    try {
      final printings = await _printingsGateway.printingsIn(oracle, language);
      final q = state.preview;
      if (isClosed || q == null) return;
      emit(
        state.copyWith(
          preview: q.copyWith(
            languagePrintings: {...q.languagePrintings, key: printings},
          ),
        ),
      );
      // FT-082 : la bande, 30 impressions au plus (Plaines, Forêt…).
      unawaited(_checkScans(printings.take(_bandScans).map(_askOf)));
    } on SourceError {
      // Pas de repère : la bande reste utilisable, on retentera à la
      // prochaine ouverture.
    } finally {
      _languageLoads.remove('lang/$key');
    }
  }

  /// « Réessayer » du menu des langues.
  Future<void> retryLanguages() async {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null) return;
    emit(
      state.copyWith(
        preview: p.copyWith(
          printLanguagesFailed: {...p.printLanguagesFailed}
            ..remove(card.printKey),
        ),
      ),
    );
    await _loadOpenLanguages();
  }

  /// Sélecteur « Langue » (FT-080) : [language] s'écrit `[xx]` sur les
  /// lignes du groupe ouvert, même égale à la préférence ; `null` (« Langue
  /// préférée ») retire le suffixe. Deux groupes de même impression et même
  /// langue fusionnent (FT-065). Le groupe reste ouvert.
  Future<void> setGroupLanguage(CardLanguage? language) async {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || state.phase != ForgePhase.preview) {
      return;
    }
    if (p.openLanguage == null || card.explicitLang == language) return;
    final ref = p.openCopyRef;
    final slots = p.slotsOf(card.groupId);
    if (ref != null && ref.groupId == card.groupId && slots.length > 1) {
      // FT-122 : la langue de l'exemplaire ouvert seul ; il garde sa place.
      final moved = card.withExplicitLang(language);
      final art = CopyArt.of(moved);
      final existing = p.groupForArt(card.groupId, art);
      final groups = <PreviewCard>[];
      for (final g in p.groupOf(card.groupId)) {
        if (g.key == card.key) {
          if (g.qty > 1) groups.add(g.withQty(g.qty - 1));
        } else if (existing != null && g.key == existing.key) {
          groups.add(g.withQty(g.qty + 1));
        } else {
          groups.add(g);
        }
      }
      if (existing == null) groups.add(moved.withQty(1));
      _writeGroups(
        p,
        card,
        groups,
        open: existing?.key ?? card.key,
        slots: CopySlots.assign(slots, ref.index, art),
      );
    } else {
      final groups = [
        for (final g in p.groupOf(card.groupId))
          g.key == card.key ? g.withExplicitLang(language) : g,
      ];
      final merged = <PreviewCard>[];
      var target = card.key;
      for (final g in groups) {
        final i = merged.indexWhere(
          (m) =>
              m.design == null &&
              g.design == null &&
              m.missingDesign == g.missingDesign &&
              m.mpc == g.mpc &&
              m.mpcBack == g.mpcBack &&
              m.keptMpc == g.keptMpc &&
              m.printKey == g.printKey &&
              m.explicitLang == g.explicitLang &&
              m.sides == g.sides,
        );
        if (i < 0) {
          merged.add(g);
        } else {
          if (g.key == card.key) target = merged[i].key;
          merged[i] = merged[i].withQty(merged[i].qty + g.qty);
        }
      }
      _writeGroups(p, card, merged, open: target);
    }
    final ok = await _rebuildCards(
      preferred: state.settings.preferredLanguage,
      reresolve: true,
    );
    final q = state.preview;
    if (!ok || isClosed || q == null) return;
    // Le groupe rouvert : même impression, même art MPC, langue choisie.
    final reopened = q.cards
        .where(
          (c) =>
              c.groupId == card.groupId &&
              c.printKey == card.printKey &&
              c.mpc == card.mpc &&
              c.mpcBack == card.mpcBack &&
              c.keptMpc == card.keptMpc &&
              c.explicitLang == language &&
              c.sides == card.sides,
        )
        .firstOrNull;
    if (reopened != null && reopened.key != q.open) {
      emit(state.copyWith(preview: q.copyWith(open: reopened.key)));
    }
    await _loadOpenLanguages();
  }

  Future<void> retryPrintings() async {
    final oracle = state.preview?.openCard?.identity;
    if (oracle == null) return;
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(printings: PrintingsLoad.loading),
      ),
    );
    await _loadPrintings(oracle);
  }

  Future<void> _loadPrintings(String oracle) async {
    List<Printing> printings;
    try {
      printings = await _printingsGateway.printings(
        oracle,
        multilingual: false,
      );
    } on SourceError {
      if (isClosed || state.preview == null) return;
      emit(
        state.copyWith(
          preview: state.preview!.copyWith(printings: PrintingsLoad.failed),
        ),
      );
      return;
    }
    if (isClosed || state.preview == null) return;
    final p = state.preview!;
    emit(
      state.copyWith(
        preview: p.copyWith(
          catalogs: {...p.catalogs, oracle: printings},
          // Si l'utilisateur a déjà fermé le panneau, on garde juste le mémo.
          printings: p.open == null ? p.printings : PrintingsLoad.ready,
        ),
      ),
    );
  }
}

_ScanAsk _askOf(Printing p) => (
  set: p.set,
  number: p.number,
  lang: p.lang,
  name: p.name,
  printedName: p.printedName,
  twoSided: p.backThumbnailUrl != null,
  lowRes: p.lowRes,
);

List<PreviewCard> _sharpIn(PreviewState p, List<PreviewCard> cards) => [
  for (final c in cards)
    c.lowRes && p.isSharp(c.set, c.number, c.lang.code)
        ? c.sharpened(
            scan: p.scans[PreviewState.sharpKey(c.set, c.number, c.lang.code)],
          )
        : c,
];
