part of '../forge_cubit.dart';

/// Choix des arts : variantes, exemplaires, filtres, quantités, annulation.
mixin _ArtChoiceOps on _ForgeCubitBase {
  /// FT-134 : compteur « Exemplaires » du panneau d'une carte. « + » ajoute
  /// un exemplaire avec l'art du dernier, à sa suite, et l'ouvre (QB3) ;
  /// « − » retire le dernier (Q2), jamais sous 1 (Q3). Seule la quantité de
  /// la ligne de cet art change dans la decklist (Q4). Sans effet sur un
  /// jeton (FT-125 a son compteur).
  void stepCardCopies(String groupId, int delta) {
    final p = state.preview;
    if (p == null || delta == 0) return;
    final groups = p.groupOf(groupId);
    if (groups.isEmpty || groups.any((g) => _isToken(p, g.key))) return;
    final step = delta.sign;
    final total = p.copyTotal(groupId);
    final next = total + step;
    if (next < 1) return;
    final slots = total >= 2
        ? p.slotsOf(groupId)
        : List.filled(total, CopyArt.of(groups.first));
    final last = slots.last;
    final owner = groups.firstWhere((g) => CopyArt.of(g) == last);
    final updated = [
      for (final g in groups)
        if (g.key != owner.key)
          g
        else if (g.qty + step > 0)
          g.withQty(g.qty + step),
    ];
    final nextSlots = step > 0
        ? [...slots, last]
        : slots.sublist(0, slots.length - 1);
    var open = p.open;
    var copy = p.openCopy;
    if (open != null && groups.any((g) => g.key == open)) {
      // L'exemplaire ajouté s'ouvre ; un exemplaire ouvert retiré laisse
      // la place au nouveau dernier.
      final index = step > 0
          ? next - 1
          : (p.openCopyRef?.index ?? 0).clamp(0, next - 1);
      open = updated.firstWhere((g) => CopyArt.of(g) == nextSlots[index]).key;
      copy = next >= 2 ? CopyRef(groupId, index) : null;
    }
    final text = stepCardLine(
      state.input.text ?? '',
      parser: _parser,
      lineKeys: owner.lineKeys,
      delta: step,
      // FT-139 : la ligne des mêmes côtés à imprimer.
      where: owner.dfc ? (e) => e.sides == owner.sides : null,
      art: LineArt(
        design: owner.design?.name ?? owner.missingDesign,
        lang: owner.explicitLang,
        mpc: owner.writtenMpc,
        mpcBack: owner.writtenMpcBack,
        ignoreMpc: owner.design != null,
        ignoreMpcBack: owner.design != null || !owner.dfc,
      ),
    );
    final placed = _placeCopies(
      p,
      groups.first,
      updated,
      open: open,
      slots: nextSlots,
    );
    final first = p.cards.indexWhere((c) => c.groupId == groupId);
    final rest = [
      for (final c in p.cards)
        if (c.groupId != groupId) c,
    ];
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: _withFill(
          p.copyWith(
            cards: [
              ...rest.sublist(0, first),
              ...placed.$1,
              ...rest.sublist(first),
            ],
            open: open,
            openCopy: copy,
            copySlots: placed.$2,
            summary: _summaryOf(text),
            undo: null,
          ),
        ),
      ),
    );
  }

  /// FT-139 (Q8) : « Côtés à imprimer » de l'exemplaire ouvert de [groupId]
  /// (le premier à défaut), une carte à deux côtés ; `null` (« Selon le
  /// réglage ») retire l'exception. Sa ligne se sépare de celles des autres
  /// exemplaires, ou rejoint celle qui devient égale ; à un seul exemplaire,
  /// seul le suffixe `[côtés: …]` change. Le pied suit. Pas pour un jeton ni
  /// pour une carte à une face.
  void setCardSides(String groupId, TwoSidedPrint? sides) {
    final p = state.preview;
    if (p == null) return;
    final groups = p.groupOf(groupId);
    if (groups.isEmpty || groups.any((g) => _isToken(p, g.key))) return;
    if (!groups.first.dfc) return;
    final slots = p.slotsOf(groupId);
    if (slots.isEmpty) {
      final card = groups.first;
      if (card.sides == sides) return;
      final updated = card.withSides(sides);
      final text = rewriteCardSides(
        state.input.text ?? '',
        parser: _parser,
        lineKeys: _cardLineKeys(groups),
        sides: sides,
      );
      emit(
        state.copyWith(
          input: _inputWithText(state.input, text),
          preview: _withFill(
            p.copyWith(
              cards: [for (final c in p.cards) c.key == card.key ? updated : c],
              open: p.open == card.key ? updated.key : p.open,
              // La tuile garde la face qu'elle montre.
              flipped: {
                for (final k in p.flipped) k == card.key ? updated.key : k,
              },
              undo: null,
            ),
          ),
        ),
      );
      return;
    }
    final ref = p.openCopyRef;
    final index = ref?.groupId == groupId ? ref!.index : 0;
    if (index >= slots.length || slots[index].sides == sides) return;
    final card = p.groupForArt(groupId, slots[index])!;
    final wanted = card.withSides(sides);
    final updated =
        p.groupForArt(groupId, CopyArt.of(wanted)) ?? wanted.apartFrom(groups);
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: updated.key,
      count: 1,
    );
    _writeGroups(
      p,
      card,
      [
        for (final g in move.groups)
          (groups.where((c) => c.key == g.key).firstOrNull ?? updated)
              .onOwnLine(g.qty),
      ],
      open: ref?.groupId == groupId ? updated.key : p.open,
      slots: CopySlots.assign(slots, index, CopyArt.of(updated)),
    );
    emit(
      state.copyWith(
        preview: _withFill(
          state.preview!.copyWith(summary: _summaryOf(state.input.text ?? '')),
        ),
      ),
    );
  }

  /// Clés des lignes de la carte de [groups] : celles de ses groupes, et
  /// celles que la résolution a reconnues comme elle (`1 Valki` portant un
  /// design perso, liée depuis à son impression).
  @override
  Set<CardKey> _cardLineKeys(List<PreviewCard> groups) => {
    for (final g in groups) ...g.lineKeys,
    if (_lastResolve case final r?)
      for (final MapEntry(:key, :value) in r.resolved.entries)
        if (value.identity != null && value.identity == groups.first.identity)
          key,
  };

  /// FT-134 : « Retirer du deck ». La carte quitte la grille et toutes ses
  /// lignes la decklist ; le panneau se ferme ; « … retirée du deck ·
  /// Annuler » rétablit le texte et l'Aperçu d'avant (Q5). Pas pour la
  /// seule carte du deck (Q3). Les jetons ne changent pas (Q8) : pour que
  /// Forger imprime ce qui est à l'écran, la section `// Jetons` s'écrit
  /// comme après toute action sur eux (FT-021).
  void removeCard(String groupId) {
    final p = state.preview;
    if (p == null || !p.canRemoveCard(groupId)) return;
    final groups = p.groupOf(groupId);
    final before = state.input.text ?? '';
    var text = removeCardLines(
      before,
      parser: _parser,
      lineKeys: {for (final g in groups) ...g.lineKeys},
    );
    if (p.tokens.isNotEmpty && !_parser.parse(text).hasTokenSection) {
      text = writeTokenSection(text, [
        for (final pairing in p.tokenPairings) _pairingLine(p, pairing),
      ]);
    }
    final openHere = p.open != null && groups.any((g) => g.key == p.open);
    final shown = groups.first;
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: _withFill(
          p.copyWith(
            cards: [
              for (final c in p.cards)
                if (c.groupId != groupId) c,
            ],
            copySlots: {...p.copySlots}..remove(groupId),
            flippedCopies: {
              for (final r in p.flippedCopies)
                if (r.groupId != groupId) r,
            },
            open: openHere ? null : p.open,
            openCopy: openHere ? null : p.openCopy,
            summary: _summaryOf(text),
            undo: PreviewUndo(
              kind: PreviewUndoKind.removed,
              name: shown.name,
              qty: p.copyTotal(groupId),
              code: shown.code,
              previousText: before,
              previous: p.copyWith(undo: null),
            ),
          ),
        ),
      ),
    );
  }

  /// FT-134 : le résumé du haut (« 20 lignes, 22 cartes ») recalculé sur la
  /// decklist réécrite, comme à l'ouverture de l'Aperçu.
  RunSummary _summaryOf(String text) {
    final parsed = _parser.parse(text);
    return RunSummary(
      lineCount: parsed.entries.length,
      cardCount: parsed.entries.fold(0, (sum, e) => sum + e.qty),
    );
  }

  @override
  void _emitPreview(PreviewState p) => emit(state.copyWith(preview: p));

  void closeCard() {
    final p = state.preview;
    if (p == null) return;
    emit(
      state.copyWith(
        preview: p.copyWith(
          open: null,
          openCopy: null,
          printings: PrintingsLoad.idle,
          // FT-124 : fermer le panneau retire les filtres.
          filters: ArtFilters.none,
        ),
      ),
    );
  }

  /// Choisir une impression : réécrit la ligne de decklist et met la tuile à
  /// jour. Immédiat, pas de validation.
  @override
  void selectVariant(ArtworkVariant variant) {
    final card = state.preview?.openCard;
    // FT-080 AC-0 : sa propre impression (toutes langues) ne change rien.
    // FT-138 : sauf si la carte porte un art MPC, que ce choix retire.
    if (card != null &&
        card.design == null &&
        !card.hasMpc &&
        variant.key == card.printKey) {
      return;
    }
    _selectVariant(variant);
    unawaited(_loadOpenLanguages());
    // FT-079 : une impression choisie pour un groupe non anglais est relue
    // dans sa langue (ou retombe en anglais).
    if (card == null ||
        state.preview?.tokens.any((t) => t.key == card.key) == true) {
      return;
    }
    final wanted = card.explicitLang ?? state.settings.preferredLanguage;
    if (wanted != CardLanguage.en && _languageLocalizer != null) {
      unawaited(
        _rebuildCards(
          preferred: state.settings.preferredLanguage,
          reresolve: true,
        ),
      );
    }
  }

  void _selectVariant(ArtworkVariant variant) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null) return;
    var updated = card.withPrinting(
      set: variant.set,
      number: variant.number,
      thumbnailUrl: variant.primary.thumbnailUrl,
      backThumbnailUrl: variant.primary.backThumbnailUrl,
      unknownFrame: variant.primary.illustration == null,
      large: variant.primary.faces,
      details: variant.primary.details,
    );
    if (updated.key == card.key) return;
    if (p.tokens.any((t) => t.key == card.key) && p.openCopyRef == null) {
      // Un jeton ouvert en entier (mobile) : la section est réécrite avec sa
      // nouvelle impression, les dos choisis suivent la nouvelle clé
      // (FT-024) ; FT-113 AC-9 : le compteur répartit le jeton. FT-125 : un
      // exemplaire ouvert suit le chemin des cartes.
      _replaceToken(p, card.key, updated, count: p.applyTo);
      return;
    }
    final groups = p.groupOf(card.groupId);
    final n = p.applyTo;
    if (!_isToken(p, card.key) &&
        groups.length == 1 &&
        n == card.qty &&
        card.lineKeys.length == 1 &&
        card.design == null &&
        !card.hasMpc &&
        card.lang == CardLanguage.en) {
      // Le geste FT-009 : toutes les lignes de la carte changent d'impression.
      final text = rewriteDecklist(
        state.input.text ?? '',
        key: card.decklistKey,
        set: variant.set,
        number: variant.number,
        parser: _parser,
      );
      emit(
        state.copyWith(
          input: _inputWithText(state.input, text),
          preview: p.copyWith(
            cards: [for (final c in p.cards) c.key == card.key ? updated : c],
            open: updated.key,
            undo: null,
          ),
        ),
      );
      return;
    }
    // FT-138 : retirer un art MPC rejoint les exemplaires qui portent déjà
    // cette impression dans la même langue, et eux seuls.
    if (card.hasMpc) {
      updated =
          p.groupForArt(card.groupId, CopyArt.of(updated)) ??
          updated.apartFrom(groups);
    }
    final to = updated.key;
    // FT-065 : n exemplaires partent vers l'impression visée.
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: to,
      count: n,
    );
    PreviewCard build(SplitGroup g) {
      final existing = groups.where((c) => c.key == g.key).firstOrNull;
      return (existing ?? updated).onOwnLine(g.qty);
    }

    final target = move.groups.firstWhere((g) => g.key == to);
    _writeGroups(
      p,
      card,
      [for (final g in move.groups) build(g)],
      open: to,
      // FT-122 : pas de message pour un exemplaire.
      undo: move.merged && p.openCopyRef == null
          ? PreviewUndo(
              kind: PreviewUndoKind.merged,
              name: card.name,
              qty: target.qty,
              code: cardCode(variant.set, variant.number),
              previousText: state.input.text ?? '',
              previous: p.copyWith(undo: null),
            )
          : null,
    );
  }

  // --- Exemplaires (FT-122) -------------------------------------------------

  /// Ouvre l'exemplaire [index] de la carte [groupId] : le panneau montre
  /// son art ; un clic sur une impression ne change que lui.
  Future<void> openCopy(String groupId, int index) async {
    final p = state.preview;
    if (p == null) return;
    final slots = p.slotsOf(groupId);
    if (index < 0 || index >= slots.length) return;
    final group = p.groupForArt(groupId, slots[index]);
    if (group == null) return;
    final same = p.openCopyRef?.groupId == groupId;
    // Les places réconciliées deviennent celles de la session.
    emit(
      state.copyWith(
        preview: p.copyWith(copySlots: {...p.copySlots, groupId: slots}),
      ),
    );
    await _openGroup(group.key, copy: CopyRef(groupId, index), keepUndo: same);
  }

  /// Desktop (FT-122) : ouvre le premier exemplaire qui porte le groupe
  /// [key] ; une carte à 1 exemplaire ou un jeton s'ouvre en entier.
  Future<void> openFirstCopy(CardKey key) async {
    final p = state.preview;
    final card = p?.cardFor(key);
    if (p == null || card == null) return;
    final slots = p.slotsOf(card.groupId);
    final index = slots.indexOf(CopyArt.of(card));
    if (index < 0) return openCard(key);
    await openCopy(card.groupId, index);
  }

  /// Exemplaire précédent (−1) ou suivant (+1) de la carte ouverte, en
  /// boucle.
  Future<void> stepCopy(int delta) async {
    final ref = state.preview?.openCopyRef;
    if (ref == null) return;
    final n = state.preview!.slotsOf(ref.groupId).length;
    if (n < 2) return;
    await openCopy(ref.groupId, (ref.index + delta) % n);
  }

  /// « Appliquer aux N exemplaires » : l'exemplaire ouvert pour tous, son art
  /// et ses côtés à imprimer (FT-139, Q8).
  void applyToAllCopies() {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    _applyToAll(
      p,
      card,
      card,
      code: card.design?.name ?? card.mpcLabel ?? card.code,
    );
  }

  /// « Aux N » : [variant] pour tous les exemplaires de la carte ouverte.
  void applyVariantToAll(ArtworkVariant variant) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    final art = CopyArt(
      print: CardKey('${variant.set}-${variant.number}'),
      lang: card.explicitLang,
      sides: card.sides,
      keptMpc: card.keptMpc,
    );
    final target =
        p.groupForArt(card.groupId, art) ??
        card.withPrinting(
          set: variant.set,
          number: variant.number,
          thumbnailUrl: variant.primary.thumbnailUrl,
          backThumbnailUrl: variant.primary.backThumbnailUrl,
          unknownFrame: variant.primary.illustration == null,
          large: variant.primary.faces,
          details: variant.primary.details,
        );
    if (!_applyToAll(
      p,
      card,
      target,
      code: cardCode(variant.set, variant.number),
      keepSides: true,
    )) {
      return;
    }
    unawaited(_loadOpenLanguages());
    final wanted = card.explicitLang ?? state.settings.preferredLanguage;
    if (wanted != CardLanguage.en && _languageLocalizer != null) {
      unawaited(
        _rebuildCards(
          preferred: state.settings.preferredLanguage,
          reresolve: true,
        ),
      );
    }
  }

  /// Tous les exemplaires de la carte de [card] sur l'art de [target], avec
  /// ses côtés à imprimer, ou chacun les siens ([keepSides], FT-139) ; faux
  /// si rien ne change. FT-138 : un art que le jeu n'a pas ici reste à son
  /// exemplaire ; un design, lui, le remplace.
  bool _applyToAll(
    PreviewState p,
    PreviewCard card,
    PreviewCard target, {
    required String code,
    bool keepSides = false,
  }) {
    final groupId = card.groupId;
    final slots = p.slotsOf(groupId);
    if (slots.length < 2) return false;
    final art = CopyArt.of(target);
    final next = [
      for (final a in slots)
        (target.design == null ? art.withKept(a.keptMpc) : art).withSides(
          keepSides ? a.sides : art.sides,
        ),
    ];
    if (listEquals(slots, next)) return false;
    final groups = {
      for (final line in CopySlots.lines(next))
        line.art:
            (p.groupForArt(groupId, line.art) ??
                    (target.design == null
                            ? target.withKept(line.art.keptMpc)
                            : target)
                        .withSides(line.art.sides))
                .onOwnLine(line.qty),
    };
    _writeGroups(
      p,
      card,
      groups.values.toList(),
      open: groups[next[p.openCopyRef!.index]]!.key,
      slots: next,
      undo: PreviewUndo(
        kind: PreviewUndoKind.appliedToAll,
        name: card.name,
        qty: slots.length,
        code: code,
        previousText: state.input.text ?? '',
        previous: p.copyWith(undo: null),
      ),
    );
    return true;
  }

  /// FT-124 : « Pleine illustration ».
  void setFullArtFilter(bool on) => _setFilters((f) => f.copyWith(fullArt: on));

  /// FT-124 : extension [code] ; `null` retire le filtre.
  void setSetFilter(String? code) => _setFilters((f) => f.copyWith(set: code));

  /// FT-124 : artiste [name] ; `null` retire le filtre.
  void setArtistFilter(String? name) =>
      _setFilters((f) => f.copyWith(artist: name));

  /// FT-124 : « Tout retirer », « Retirer les filtres ».
  void clearFilters() => _setFilters((_) => ArtFilters.none);

  void _setFilters(ArtFilters Function(ArtFilters) change) {
    final p = state.preview;
    if (p == null || p.open == null) return;
    final next = change(p.filters);
    if (next == p.filters) return;
    emit(state.copyWith(preview: p.copyWith(filters: next)));
  }

  /// FT-123 : replie ou déplie [category] (toutes les cartes, jusqu'à la
  /// fermeture de l'app).
  void toggleCategory(ArtCategory category) {
    final collapsed = Set.of(state.collapsed);
    if (!collapsed.remove(category)) collapsed.add(category);
    emit(state.copyWith(collapsed: collapsed));
  }

  /// FT-123 : « Déjà appliqués » — l'art exact [art] (impression et langue,
  /// ou design) pour l'exemplaire ouvert seul.
  void applyArtToCopy(CopyArt art) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    // L'exemplaire prend l'image qu'il voit ; il garde l'art indisponible de
    // sa ligne (FT-138) et ses côtés à imprimer (FT-139).
    final own = (art.design == null ? art.withKept(card.keptMpc) : art)
        .withSides(card.sides);
    if (CopyArt.of(card) == own) return;
    final groups = p.groupOf(card.groupId);
    // Une image déjà portée : un exemplaire rejoint le groupe qui la montre,
    // ou en fait un à côté.
    final shown = p.groupShowing(card.groupId, art);
    final target =
        p.groupForArt(card.groupId, own) ??
        (art.design == null ? shown?.withKept(own.keptMpc) : shown)
            ?.withSides(card.sides)
            .apartFrom(groups);
    if (target == null) return;
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: target.key,
      count: 1,
    );
    _writeGroups(p, card, [
      for (final g in move.groups)
        (groups.where((c) => c.key == g.key).firstOrNull ?? target).onOwnLine(
          g.qty,
        ),
    ], open: target.key);
    unawaited(_loadOpenLanguages());
  }

  /// FT-123 : « Aux N » sur un design perso.
  void applyDesignToAll(Design design) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.openCopyRef == null) return;
    final target =
        p.groupForArt(
          card.groupId,
          CopyArt(design: design.id, sides: card.sides),
        ) ??
        card.withDesign(design);
    _applyToAll(p, card, target, code: design.name, keepSides: true);
  }

  /// Retourne l'exemplaire [ref] sur son verso (ou son recto).
  void toggleCopyFace(CopyRef ref) {
    final p = state.preview;
    if (p == null) return;
    final flipped = Set.of(p.flippedCopies);
    if (!flipped.remove(ref)) flipped.add(ref);
    emit(state.copyWith(preview: p.copyWith(flippedCopies: flipped)));
  }

  /// Dépôt d'une image sur un exemplaire de l'éventail (FT-122) : le
  /// cadrage vise cet exemplaire.
  Future<void> dropDesignOnCopy(CopyRef ref, String path) async {
    await openCopy(ref.groupId, ref.index);
    if (isClosed || state.preview?.openCopyRef != ref) return;
    await importDesign(path);
  }

  /// « Annuler » (FT-065) : la decklist et l'Aperçu d'avant la dernière
  /// fusion ou le dernier regroupement ; les catalogues chargés entre-temps
  /// restent.
  void undoPreview() {
    final p = state.preview;
    final undo = p?.undo;
    if (p == null || undo == null) return;
    emit(
      state.copyWith(
        input: _inputWithText(state.input, undo.previousText),
        settings: undo.previousLanguage == null
            ? state.settings
            : state.settings.copyWith(preferredLanguage: undo.previousLanguage),
        preview: undo.previous.copyWith(
          catalogs: p.catalogs,
          designs: p.designs,
          undo: null,
          zoom: null,
          // FT-138 : une recherche finie entre-temps n'est pas oubliée.
          mpc: undo.previous.openCard?.groupId == p.openCard?.groupId
              ? p.mpc
              : null,
        ),
      ),
    );
  }

  void dismissUndo() {
    final p = state.preview;
    if (p == null || p.undo == null) return;
    emit(state.copyWith(preview: p.copyWith(undo: null)));
  }
}
