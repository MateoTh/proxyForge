part of '../forge_cubit.dart';

/// Mes designs : import, recadrage, application, renommage, suppression.
mixin _DesignOps on _ForgeCubitBase {
  // --- Mes designs (FT-077, maquette refs/designs-perso) --------------------

  @override
  Future<List<Design>> _loadDesigns() async {
    final store = _designStore;
    if (store == null) return const [];
    try {
      return await store.load();
    } on Object {
      return const [];
    }
  }

  void _notice(DesignNotice notice) {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(notice: notice, crop: null)));
  }

  void dismissNotice() {
    final p = state.preview;
    if (p == null || p.notice == null) return;
    emit(state.copyWith(preview: p.copyWith(notice: null)));
  }

  /// La carte ouverte, si elle peut recevoir un design : une carte ou un
  /// jeton (FT-113) dont on connaît l'`oracle_id`.
  PreviewCard? _designTarget(PreviewState p) {
    final card = p.openCard;
    if (card == null || card.identity == null) return null;
    return card;
  }

  @override
  bool _isToken(PreviewState p, CardKey key) =>
      p.tokens.any((t) => t.key == key);

  /// FT-113 : remplace le jeton [from] par [updated] (design, impression ou
  /// retour à Scryfall) et réécrit la section ; les dos choisis suivent la
  /// nouvelle clé. Un autre jeton qui a déjà cette clé absorbe ses
  /// exemplaires. AC-9 : avec [count] < ses exemplaires, seuls [count]
  /// partent — un nouveau jeton placé avant l'original, qui garde le reste
  /// et ses dos.
  @override
  void _replaceToken(
    PreviewState p,
    CardKey from,
    PreviewCard updated, {
    PreviewUndo? undo,
    int? count,
  }) {
    final moved = p.tokenFor(from);
    if (moved == null) return;
    final to = updated.key;
    final target = to == from
        ? null
        : p.tokens.where((t) => t.key == to).firstOrNull;
    final n = (count ?? moved.card.qty).clamp(1, moved.card.qty);
    if (n < moved.card.qty && to != from) {
      final split = <PreviewToken>[];
      for (final t in p.tokens) {
        if (t.key == from) {
          if (target == null) {
            split.add(
              PreviewToken(
                card: updated.withQty(n),
                kind: moved.kind,
                enabled: moved.enabled,
                creators: moved.creators,
              ),
            );
          }
          split.add(t.copyWith(card: t.card.withQty(t.card.qty - n)));
        } else if (t.key == to) {
          split.add(t.copyWith(card: t.card.withQty(t.card.qty + n)));
        } else {
          split.add(t);
        }
      }
      _emitTokens(p.copyWith(tokens: split, open: to, undo: undo));
      return;
    }
    final tokens = <PreviewToken>[];
    for (final t in p.tokens) {
      if (t.key == from) {
        if (target == null) tokens.add(t.copyWith(card: updated));
      } else if (target != null && t.key == to) {
        tokens.add(
          t.copyWith(
            card: t.card.withQty(t.card.qty + moved.card.qty),
            enabled: t.enabled || moved.enabled,
          ),
        );
      } else {
        tokens.add(t);
      }
    }
    CardKey? remap(CardKey? k) => k == from ? to : k;
    final pins = <CardKey, CardKey?>{};
    for (final MapEntry(key: k, value: v) in p.tokenPins.entries) {
      final front = remap(k)!;
      final back = remap(v);
      if (back == front) continue;
      pins.putIfAbsent(front, () => back);
    }
    _emitTokens(
      p.copyWith(
        tokens: tokens,
        tokenPins: pins,
        open: p.open == from ? to : p.open,
        undo: undo,
      ),
    );
  }

  /// « Importer une image » : le sélecteur d'images ([fromFiles] : le
  /// navigateur de fichiers, mobile), puis le cadrage.
  Future<void> pickDesignImage({bool fromFiles = false}) async {
    final path = fromFiles
        ? await _pathPicker.pickImage(fromFiles: true)
        : await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    await importDesign(path);
  }

  /// Ouvre le cadrage de [path] pour la carte ouverte ; un fichier illisible
  /// est refusé avec un message.
  @override
  Future<void> importDesign(String path) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return;
    final card = _designTarget(p);
    if (card == null) return;
    final size = await store.measure(path);
    if (isClosed || state.preview == null) return;
    if (size == null) return _notice(DesignNotice.unreadable);
    final base = path.split(RegExp(r'[/\\]')).last;
    final dot = base.lastIndexOf('.');
    final suggested =
        card.missingDesign ??
        p.designs.uniqueName(dot > 0 ? base.substring(0, dot) : base);
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(
          notice: null,
          undo: null,
          crop: CropSession(
            sourcePath: path,
            frame: CropFrame.initial(size, format: _game.format),
            cardName: card.name,
            code: card.code,
            suggestedName: suggested,
            // FT-122 : une image manquante se répare pour tous les
            // exemplaires qui l'attendent ; sinon l'exemplaire ouvert.
            applyTo: card.missingDesign != null ? card.qty : p.applyTo,
            dfc: card.dfc,
            target: card.key,
          ),
        ),
      ),
    );
  }

  /// Dépôt d'une image sur une tuile (desktop) : la carte s'ouvre, le
  /// cadrage vise tous ses exemplaires.
  Future<void> dropDesignOn(CardKey key, String path) async {
    if (state.preview?.cardFor(key) == null) return;
    await openCard(key);
    if (isClosed) return;
    await importDesign(path);
  }

  /// Choisit le verso perso puis le cadre.
  Future<void> pickDesignBack() async {
    final path = await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    await importDesignBack(path);
  }

  /// Verso perso d'une carte double face, cadré à part.
  Future<void> importDesignBack(String path) async {
    final p = state.preview;
    final crop = p?.crop;
    final store = _designStore;
    if (p == null || crop == null || store == null) return;
    final size = await store.measure(path);
    if (isClosed || state.preview?.crop == null) return;
    if (size == null) return _notice(DesignNotice.unreadable);
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(
          crop: state.preview!.crop!.copyWith(
            back: CropSide(
              sourcePath: path,
              frame: CropFrame.initial(size, format: _game.format),
            ),
          ),
        ),
      ),
    );
  }

  /// Zoom / déplacement du cadre ([back] : celui du verso).
  void updateCrop(CropFrame frame, {bool back = false}) {
    final p = state.preview;
    final crop = p?.crop;
    if (p == null || crop == null) return;
    final next = !back
        ? crop.copyWith(frame: frame)
        : switch (crop.back) {
            final side? => crop.copyWith(
              back: CropSide(sourcePath: side.sourcePath, frame: frame),
            ),
            null => crop,
          };
    emit(state.copyWith(preview: p.copyWith(crop: next)));
  }

  void cancelCrop() {
    final p = state.preview;
    if (p == null || p.crop == null) return;
    emit(state.copyWith(preview: p.copyWith(crop: null)));
  }

  /// « Enregistrer et appliquer » : le design rejoint Mes designs et prend
  /// les exemplaires visés ; en remplacement, seules les images changent.
  /// Rend l'erreur de nom, sans rien changer.
  Future<DesignNameError?> confirmCrop(String name) async {
    final p = state.preview;
    final crop = p?.crop;
    final store = _designStore;
    if (p == null || crop == null || store == null) return null;
    final front = DesignSource(path: crop.sourcePath, rect: crop.frame.rect);
    final back = switch (crop.back) {
      final b? => DesignSource(path: b.sourcePath, rect: b.frame.rect),
      null => null,
    };
    if (crop.replacing case final old?) {
      final Design replaced;
      try {
        replaced = await store.replaceImage(old, front: front, back: back);
      } on Object {
        if (!isClosed) _notice(DesignNotice.saveFailed);
        return null;
      }
      if (isClosed || state.preview == null) return null;
      final q = state.preview!;
      emit(
        state.copyWith(
          preview: q.copyWith(
            designs: q.designs.replacing(old, replaced),
            cards: [
              for (final c in q.cards)
                c.design?.id == old.id ? c.withDesign(replaced) : c,
            ],
            // FT-113 : les jetons du deck ouvert suivent.
            tokens: [
              for (final t in q.tokens)
                t.card.design?.id == old.id
                    ? t.copyWith(card: t.card.withDesign(replaced))
                    : t,
            ],
            tokenPins: _remapPins(
              q.tokenPins,
              CardKey('perso-${old.id}'),
              CardKey('perso-${replaced.id}'),
            ),
            open: q.openCard?.design?.id == old.id
                ? q.openCard!.withDesign(replaced).key
                : q.open,
            crop: null,
          ),
        ),
      );
      return null;
    }
    final card = crop.target == null ? null : p.cardFor(crop.target!);
    final oracle = card?.identity;
    if (card == null || oracle == null) return null;
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final error = p.designs.nameError(trimmed);
    if (error != null) return error;
    final Design design;
    try {
      design = await store.add(
        name: trimmed,
        identity: oracle,
        cardName: card.name,
        front: front,
        back: back,
        game: _game.id,
      );
    } on Object {
      if (!isClosed) _notice(DesignNotice.saveFailed);
      return null;
    }
    if (isClosed || state.preview == null) return null;
    final q = state.preview!.copyWith(
      designs: state.preview!.designs.withDesign(design),
      crop: null,
    );
    final current = q.cardFor(card.key);
    if (current == null) {
      emit(state.copyWith(preview: q));
      return null;
    }
    _applyDesign(
      q,
      current,
      design,
      crop.applyTo,
      kind: PreviewUndoKind.designImported,
      previous: p.copyWith(crop: null, undo: null),
    );
    return null;
  }

  /// Un design proposé dans la bande : appliqué aux exemplaires du compteur.
  void selectDesign(Design design) {
    final p = state.preview;
    if (p == null) return;
    final card = _designTarget(p);
    if (card == null || card.design?.id == design.id) return;
    _applyDesign(
      p,
      card,
      design,
      p.applyTo,
      kind: PreviewUndoKind.designApplied,
      previous: p.copyWith(undo: null),
    );
  }

  void _applyDesign(
    PreviewState p,
    PreviewCard card,
    Design design,
    int count, {
    required PreviewUndoKind kind,
    required PreviewState previous,
  }) {
    final updated = card.withDesign(design);
    // FT-113 : un jeton ouvert en entier prend le design pour ses
    // exemplaires du compteur ; FT-125 : un exemplaire suit les cartes.
    if (_isToken(p, card.key) && p.openCopyRef == null) {
      return _replaceToken(
        p,
        card.key,
        updated,
        count: count,
        undo: PreviewUndo(
          kind: kind,
          name: design.name,
          qty: count.clamp(1, card.qty),
          code: card.code,
          previousText: state.input.text ?? '',
          previous: previous,
        ),
      );
    }
    final groups = p.groupOf(card.groupId);
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: updated.key,
      count: count,
    );
    final n = count.clamp(1, card.qty);
    // Maquette A3 : un nouveau groupe perso se place avant sa source.
    final ordered = List.of(move.groups);
    final created = ordered.indexWhere((g) => g.key == updated.key);
    final source = ordered.indexWhere((g) => g.key == card.key);
    if (!move.merged && created > 0 && source == created - 1) {
      ordered.insert(source, ordered.removeAt(created));
    }
    _writeGroups(
      p,
      card,
      [
        for (final g in ordered)
          (groups.where((c) => c.key == g.key).firstOrNull ?? updated)
              .onOwnLine(g.qty),
      ],
      open: updated.key,
      undo: PreviewUndo(
        kind: kind,
        name: design.name,
        qty: n,
        code: card.code,
        previousText: state.input.text ?? '',
        previous: previous,
      ),
    );
  }

  /// « Revenir à Scryfall » : les exemplaires du compteur, design ou art MPC,
  /// reprennent l'impression de la ligne.
  void revertToScryfall() {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null) return;
    if (card.design == null && !card.hasMpc) return;
    final plain = card.withoutDesign();
    // FT-138 : un art retiré rejoint les exemplaires de son impression dans
    // la même langue, et eux seuls.
    final target =
        p.groupForArt(card.groupId, CopyArt.of(plain)) ??
        plain.apartFrom(p.groupOf(card.groupId));
    if (_isToken(p, card.key) && p.openCopyRef == null) {
      return _replaceToken(p, card.key, target, count: p.applyTo);
    }
    final groups = p.groupOf(card.groupId);
    final move = CardSplit.move(
      [for (final g in groups) SplitGroup(g.key, g.qty)],
      from: card.key,
      to: target.key,
      count: p.applyTo,
    );
    _writeGroups(p, card, [
      for (final g in move.groups)
        (groups.where((c) => c.key == g.key).firstOrNull ?? target).onOwnLine(
          g.qty,
        ),
    ], open: target.key);
    // FT-138 : l'impression est relue dans sa langue.
    final preferred = state.settings.preferredLanguage;
    if ((card.hasMpc || card.explicitLang != null) &&
        (card.explicitLang ?? preferred) != CardLanguage.en &&
        !_isToken(p, card.key) &&
        _languageLocalizer != null) {
      unawaited(_rebuildCards(preferred: preferred, reresolve: true));
    }
  }

  /// FT-099 « Garder CODE » : la ligne d'une image manquante perd son
  /// suffixe de design et garde son impression ; le panneau ne s'ouvre pas.
  @override
  void keepPrinting(CardKey key) {
    final p = state.preview;
    final card = p?.cardFor(key);
    if (p == null || card == null || card.missingDesign == null) return;
    if (_isToken(p, key)) {
      return _replaceToken(p, key, card.onOwnLine(card.qty, dropMissing: true));
    }
    _writeGroups(p, card, [
      for (final g in p.groupOf(card.groupId))
        g.onOwnLine(g.qty, dropMissing: g.key == card.key),
    ], open: p.open);
  }

  /// Renomme un design et ses suffixes dans le deck ouvert ; rend l'erreur
  /// de nom sans rien changer.
  Future<DesignNameError?> renameDesign(Design design, String name) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return null;
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final error = p.designs.nameError(trimmed, except: design);
    if (error != null) return error;
    final Design renamed;
    try {
      renamed = await store.rename(design, trimmed);
    } on Object {
      if (!isClosed) _notice(DesignNotice.saveFailed);
      return null;
    }
    if (isClosed || state.preview == null) return null;
    final q = state.preview!;
    emit(
      state.copyWith(
        input: _inputWithText(
          state.input,
          rewriteDesignName(
            state.input.text ?? '',
            from: design.name,
            to: renamed.name,
          ),
        ),
        preview: q.copyWith(
          designs: q.designs.replacing(design, renamed),
          cards: [
            for (final c in q.cards)
              c.design?.id == design.id ? c.withDesign(renamed) : c,
          ],
          tokens: [
            for (final t in q.tokens)
              t.card.design?.id == design.id
                  ? t.copyWith(card: t.card.withDesign(renamed))
                  : t,
          ],
        ),
      ),
    );
    return null;
  }

  /// « Remplacer l'image… » : cadrage d'une nouvelle image pour [design].
  Future<void> replaceDesignImage(Design design, String path) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return;
    final size = await store.measure(path);
    if (isClosed || state.preview == null) return;
    if (size == null) return _notice(DesignNotice.unreadable);
    emit(
      state.copyWith(
        preview: state.preview!.copyWith(
          notice: null,
          crop: CropSession(
            sourcePath: path,
            frame: CropFrame.initial(size, format: _game.format),
            cardName: design.cardName,
            code: '',
            suggestedName: design.name,
            applyTo: p.designUsage(design),
            dfc: design.backPath != null,
            replacing: design,
          ),
        ),
      ),
    );
  }

  /// Choisit l'image de remplacement puis ouvre son cadrage.
  Future<void> pickReplacementImage(Design design) async {
    final path = await _pathPicker.pickImage();
    if (path == null || isClosed) return;
    await replaceDesignImage(design, path);
  }

  /// Supprime un design de Mes designs ; ses exemplaires dans le deck ouvert
  /// reviennent à l'impression Scryfall de leur ligne.
  Future<void> deleteDesign(Design design) async {
    final p = state.preview;
    final store = _designStore;
    if (p == null || store == null) return;
    try {
      await store.remove(design);
    } on Object {
      if (!isClosed) _notice(DesignNotice.saveFailed);
      return;
    }
    if (isClosed || state.preview == null) return;
    final q = state.preview!;
    // FT-138 : une ligne qui portait aussi une image MPC la retrouve.
    final uncovers = _parser
        .parse(state.input.text ?? '')
        .entries
        .any(
          (e) =>
              (e.mpc != null || e.mpcBack != null) &&
              e.design != null &&
              DesignLibrary.normalize(e.design!) ==
                  DesignLibrary.normalize(design.name),
        );
    final key = CardKey('perso-${design.id}');
    final showsMpc = _game.mpc != null;
    final reverted = _groupCards([
      for (final c in q.cards)
        c.design?.id == design.id ? c.uncovered(showsMpc: showsMpc) : c,
    ]);
    // FT-113 : ses jetons reviennent à leur impression (fusionnés s'ils la
    // partagent avec un autre jeton).
    final tokenKey = q.tokens
        .where((t) => t.card.design?.id == design.id)
        .firstOrNull
        ?.card
        .uncovered(showsMpc: showsMpc)
        .key;
    final tokens = <CardKey, PreviewToken>{};
    for (final t in q.tokens) {
      final next = t.card.design?.id == design.id
          ? t.copyWith(card: t.card.uncovered(showsMpc: showsMpc))
          : t;
      tokens.update(
        next.key,
        (o) => o.copyWith(
          card: o.card.withQty(o.card.qty + next.card.qty),
          enabled: o.enabled || next.enabled,
        ),
        ifAbsent: () => next,
      );
    }
    emit(
      state.copyWith(
        input: _inputWithText(
          state.input,
          rewriteDesignName(state.input.text ?? '', from: design.name),
        ),
        preview: q.copyWith(
          designs: q.designs.without(design),
          cards: reverted,
          tokens: tokens.values.toList(),
          tokenPins: tokenKey == null
              ? q.tokenPins
              : _remapPins(q.tokenPins, key, tokenKey),
          open: q.openCard?.design?.id == design.id
              ? (tokenKey != null && _isToken(q, key)
                    ? tokenKey
                    : reverted
                          .where(
                            (c) =>
                                c.groupId == q.openCard?.groupId &&
                                c.sides == q.openCard?.sides,
                          )
                          .firstOrNull
                          ?.key)
              : q.open,
          undo: null,
        ),
      ),
    );
    if (uncovers) {
      unawaited(
        _rebuildCards(
          preferred: state.settings.preferredLanguage,
          reresolve: true,
        ),
      );
    }
  }

  /// Remplace les groupes de la carte de [card] par [cards], à leur place
  /// dans la grille, et réécrit leurs lignes (FT-065).
  @override
  void _writeGroups(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    PreviewUndo? undo,
    List<CopyArt>? slots,
  }) {
    if (_isToken(p, card.key)) {
      return _writeTokenGroups(
        p,
        card,
        groups,
        open: open,
        undo: undo,
        slots: slots,
      );
    }
    final old = p.groupOf(card.groupId);
    // FT-122 : les places des exemplaires suivent, et les lignes s'écrivent
    // dans l'ordre d'apparition des arts dans l'éventail.
    final placed = _placeCopies(p, card, groups, open: open, slots: slots);
    final cards = placed.$1;
    final text = rewriteCardLines(
      state.input.text ?? '',
      parser: _parser,
      lineKeys: _cardLineKeys(old),
      // FT-139 : sur une carte à une face, le suffixe est ignoré et gardé.
      keepSides: !card.dfc,
      groups: [
        for (final c in cards)
          CardLine(
            qty: c.qty,
            set: c.set,
            number: c.number,
            design: c.design?.name ?? c.missingDesign,
            lang: c.explicitLang,
            sides: c.sides,
            mpc: c.writtenMpc,
            mpcBack: c.writtenMpcBack,
          ),
      ],
    );
    final first = p.cards.indexWhere((c) => c.groupId == card.groupId);
    final rest = [
      for (final c in p.cards)
        if (c.groupId != card.groupId) c,
    ];
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: p.copyWith(
          cards: [...rest.sublist(0, first), ...cards, ...rest.sublist(first)],
          open: open,
          undo: undo,
          copySlots: placed.$2,
        ),
      ),
    );
  }

  /// FT-125 : [_writeGroups] pour un jeton — les arts [groups] du jeton de
  /// [card] remplacent les siens dans la liste des jetons (case, nature et
  /// créateurs gardés ; un nouvel art prend ceux de [card]), à sa place ;
  /// un dos choisi suit un art qui disparaît au profit d'un seul nouveau.
  @override
  void _writeTokenGroups(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    PreviewUndo? undo,
    List<CopyArt>? slots,
  }) {
    final groupId = card.groupId;
    final source = p.tokenFor(card.key)!;
    final placed = _placeCopies(p, card, groups, open: open, slots: slots);
    final own = [
      for (final c in placed.$1)
        switch (p.tokenFor(c.key)) {
          final t? when t.card.groupId == groupId => t.copyWith(card: c),
          _ => PreviewToken(
            card: c,
            kind: source.kind,
            enabled: source.enabled,
            creators: source.creators,
          ),
        },
    ];
    final first = p.tokens.indexWhere((t) => t.card.groupId == groupId);
    final rest = [
      for (final t in p.tokens)
        if (t.card.groupId != groupId) t,
    ];
    final tokens = [...rest.sublist(0, first), ...own, ...rest.sublist(first)];
    final before = {
      for (final t in p.tokens)
        if (t.card.groupId == groupId) t.key,
    };
    final after = {for (final t in own) t.key};
    final gone = before.difference(after);
    final created = after.difference(before);
    final keys = {for (final t in tokens) t.key};
    // FT-138 : sans catalogue, « Aux N » crée un art par suffixe gardé ; le
    // dos suit celui qui a le même. Sinon, le seul art créé.
    ({MpcArt? front, MpcArt? back})? keptOf(CardKey k) =>
        (own.where((t) => t.key == k).firstOrNull ?? p.tokenFor(k))
            ?.card
            .keptMpc;
    CardKey? remap(CardKey? k) {
      if (k == null || !gone.contains(k)) return k;
      final same = created.where((n) => keptOf(n) == keptOf(k));
      if (same.length == 1) return same.single;
      if (created.length != 1) return k;
      final claimed = gone.any((g) => keptOf(g) == keptOf(created.single));
      return claimed ? k : created.single;
    }

    final pins = <CardKey, CardKey?>{};
    for (final MapEntry(key: k, value: v) in p.tokenPins.entries) {
      final front = remap(k)!;
      final back = remap(v);
      if (back == front || !keys.contains(front)) continue;
      if (back != null && !keys.contains(back)) continue;
      pins.putIfAbsent(front, () => back);
    }
    _emitTokens(
      p.copyWith(
        tokens: tokens,
        tokenPins: pins,
        open: open,
        undo: undo,
        copySlots: placed.$2,
      ),
    );
  }

  /// Les groupes [groups] de la carte de [card] rangés dans l'ordre des
  /// places, et les places de la session (FT-122). Sans [slots], un
  /// exemplaire ouvert qui a changé d'art (un exemplaire de moins sur son
  /// art, un de plus sur celui de [open]) prend sa nouvelle place.
  @override
  (List<PreviewCard>, Map<String, List<CopyArt>>) _placeCopies(
    PreviewState p,
    PreviewCard card,
    List<PreviewCard> groups, {
    required CardKey? open,
    List<CopyArt>? slots,
  }) {
    final groupId = card.groupId;
    final lines = PreviewState.copyArts(groups);
    final total = lines.fold(0, (sum, l) => sum + l.qty);
    if (total < 2) {
      return (groups, {...p.copySlots}..remove(groupId));
    }
    var next = slots;
    if (next == null) {
      next = p.slotsOf(groupId);
      final ref = p.openCopyRef;
      final target = open == null
          ? null
          : groups.where((g) => g.key == open).firstOrNull;
      if (ref != null && ref.groupId == groupId && target != null) {
        if (ref.index < next.length) {
          final from = next[ref.index];
          final to = CopyArt.of(target);
          int count(List<CopyCount<CopyArt>> l, CopyArt a) =>
              l.where((x) => x.art == a).fold(0, (s, x) => s + x.qty);
          final before = CopySlots.lines(next);
          if (from != to &&
              count(lines, to) == count(before, to) + 1 &&
              count(lines, from) == count(before, from) - 1) {
            next = CopySlots.assign(next, ref.index, to);
          }
        }
      }
    }
    next = CopySlots.reconcile(next, lines);
    final order = [for (final l in CopySlots.lines(next)) l.art];
    final ordered = List.of(groups)
      ..sort(
        (a, b) => order
            .indexOf(CopyArt.of(a))
            .compareTo(order.indexOf(CopyArt.of(b))),
      );
    return (ordered, {...p.copySlots, groupId: next});
  }
}
