part of '../forge_cubit.dart';

/// MPC Autofill (FT-138) : la section de la carte ouverte et ses arts.
mixin _MpcOps on _ForgeCubitBase {
  /// Déplie ou replie la section. La recherche part à la première ouverture
  /// pour la carte, jamais avant.
  Future<void> toggleMpc() async {
    final section = state.preview?.mpc;
    if (section == null) return;
    final open = !section.open;
    _emitMpc(section.copyWith(open: open));
    if (open && section.load == MpcLoad.idle) await _searchMpc();
  }

  /// « Réessayer » après une panne ; sans effet après un refus.
  Future<void> retryMpc() async {
    if (state.preview?.mpc?.load != MpcLoad.failed) return;
    await _searchMpc();
  }

  /// Une recherche plus récente rend les précédentes caduques.
  int _mpcSearch = 0;

  Future<void> _searchMpc() async {
    final p = state.preview;
    final section = p?.mpc;
    final card = p?.openCard;
    final support = _game.mpc;
    if (p == null || section == null || card == null || support == null) return;
    final search = ++_mpcSearch;
    _emitMpc(section.copyWith(load: MpcLoad.loading));
    var results = const <String, List<MpcImage>>{};
    MpcLoad load;
    try {
      results = await support.catalog.search(
        MpcQuery(names: card.mpcNames, token: _isToken(p, card.key)),
      );
      load = MpcLoad.ready;
    } on MpcCatalogError catch (e) {
      load = e.refused ? MpcLoad.refused : MpcLoad.failed;
    } on MpcSearchAbandoned {
      return;
    }
    // La carte n'est plus ouverte : sa section est repartie de zéro.
    final now = state.preview?.mpc;
    if (isClosed || search != _mpcSearch || now?.load != MpcLoad.loading) {
      return;
    }
    _emitMpc(now!.copyWith(load: load, results: results));
  }

  void _emitMpc(MpcSection section) {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(mpc: section)));
  }

  /// Recto ou verso ; un créateur sans image de cette face n'est plus
  /// filtré.
  void setMpcFace(FaceSide face) {
    final p = state.preview;
    final section = p?.mpc;
    if (p == null || section == null || section.face == face) return;
    final creator = section.filters.creator;
    final known =
        creator == null || p.mpcImagesOf(face).any((i) => i.creator == creator);
    _emitMpc(
      section.copyWith(
        face: face,
        filters: known ? null : section.filters.withCreator(null),
        limit: MpcSection.page,
      ),
    );
  }

  /// Filtres et tri de la section, sans effet sur ceux des impressions.
  void setMpcFilters(MpcFilters filters) {
    final section = state.preview?.mpc;
    if (section == null || section.filters == filters) return;
    _emitMpc(section.copyWith(filters: filters, limit: MpcSection.page));
  }

  /// « Afficher plus ».
  void showMoreMpc() {
    final section = state.preview?.mpc;
    if (section == null) return;
    _emitMpc(section.copyWith(limit: section.limit + MpcSection.page));
  }

  /// Google refuse les vignettes : leur « Réessayer » disparaît.
  bool get mpcThumbnailsRefused => _game.mpc?.images.thumbnailsRefused ?? false;

  /// « Réessayer » sous une vignette.
  void retryMpcThumbnail(Uri url) => _game.mpc?.images.retryThumbnail(url);

  /// L'image [image], sur la face montrée, pour l'exemplaire ouvert.
  @override
  void applyMpc(MpcImage image) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.mpc == null) return;
    final updated = _dressed(p, card, image);
    if (CopyArt.of(updated) == CopyArt.of(card)) return;
    if (_isToken(p, card.key) && p.openCopyRef == null) {
      _replaceToken(p, card.key, updated, count: p.applyTo);
      return;
    }
    final groups = p.groupOf(card.groupId);
    final target =
        p.groupForArt(card.groupId, CopyArt.of(updated)) ??
        updated.apartFrom(groups);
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
    _relocalizeAfterDesign([card]);
  }

  /// « Aux N » : l'image pour tous les exemplaires de la carte ouverte ;
  /// chacun garde son impression, sa langue et son autre face.
  void applyMpcToAll(MpcImage image) {
    final p = state.preview;
    final card = p?.openCard;
    if (p == null || card == null || p.mpc == null) return;
    if (p.openCopyRef == null) return;
    final slots = p.slotsOf(card.groupId);
    final groups = p.groupOf(card.groupId);
    final dressed = {for (final g in groups) g.key: _dressed(p, g, image)};
    final arts = {
      for (final g in groups) CopyArt.of(g): CopyArt.of(dressed[g.key]!),
    };
    if (arts.entries.every((e) => e.key == e.value)) return;
    final merged = <CopyArt, PreviewCard>{};
    for (final g in groups) {
      final next = dressed[g.key]!;
      merged.update(
        CopyArt.of(next),
        (same) => same.onOwnLine(same.qty + g.qty),
        ifAbsent: () => next.apartFrom(merged.values).onOwnLine(g.qty),
      );
    }
    final open = merged[arts[CopyArt.of(card)]]!;
    _writeGroups(
      p,
      card,
      merged.values.toList(),
      open: open.key,
      slots: [for (final s in slots) arts[s] ?? s],
      undo: PreviewUndo(
        kind: PreviewUndoKind.appliedToAll,
        name: card.name,
        qty: slots.length,
        code: open.mpcLabel!,
        previousText: state.input.text ?? '',
        previous: p.copyWith(undo: null),
      ),
    );
    _relocalizeAfterDesign(groups);
  }

  /// [card] habillée de [image] sur la face montrée. Un recto amène le verso
  /// du même créateur s'il n'en a qu'un et que [card] n'a pas déjà un verso
  /// MPC (Q7) ; un verso ne touche pas au recto.
  PreviewCard _dressed(PreviewState p, PreviewCard card, MpcImage image) {
    if (p.mpc!.face == FaceSide.back) {
      return card.withMpc(front: card.mpc, back: image.art);
    }
    return card.withMpc(
      front: image.art,
      back: card.dfc ? card.mpcBack ?? _matchingBack(p, card, image) : null,
    );
  }

  MpcArt? _matchingBack(PreviewState p, PreviewCard card, MpcImage front) {
    if (card.mpcNames.length < 2) return null;
    final backs = p
        .mpcImagesOf(FaceSide.back)
        .where((i) => i.creator == front.creator)
        .toList();
    return backs.length == 1 ? backs.single.art : null;
  }

  /// Un groupe qui portait un design ne connaît pas son impression localisée
  /// (FT-077) : hors anglais, les cartes sont relues.
  void _relocalizeAfterDesign(List<PreviewCard> before) {
    final preferred = state.settings.preferredLanguage;
    final needed = before.any(
      (g) =>
          g.design != null && (g.explicitLang ?? preferred) != CardLanguage.en,
    );
    if (!needed || _languageLocalizer == null) return;
    unawaited(_rebuildCards(preferred: preferred, reresolve: true));
  }
}
