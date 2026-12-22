part of '../forge_cubit.dart';

/// Jetons de l'Aperçu : détection, quantités, paires recto-verso.
mixin _TokenOps on _ForgeCubitBase {
  /// Détecte et résout les jetons créés par les cartes (FT-020) et les
  /// propose : cochés si la decklist n'a pas de section (c'est ce que Forger
  /// ferait), décochés sinon. Une erreur Scryfall ne casse pas l'Aperçu :
  /// pas de proposition.
  @override
  Future<void> _loadTokens(
    ResolveResult result, {
    required bool hasSection,
    required Map<String, Set<CardKey>> creators,
  }) async {
    // EN-006 : un jeu sans jetons ne propose rien.
    final support = _game.tokens;
    final parts = support == null
        ? const <RelatedPart>[]
        : support.detector.detect(result.resolved.values);
    var found = const <ResolvedCard>[];
    if (support != null && parts.isNotEmpty) {
      try {
        found = await support.resolver.resolve(
          parts,
          excludeIdentities: {
            for (final c in result.resolved.values) ?c.identity,
          },
        );
      } on SourceError {
        found = const [];
      }
    }
    if (isClosed || state.phase != ForgePhase.preview) return;
    final p = state.preview;
    if (p == null) return;
    final proposals = [
      for (final t in found)
        if (_tokenCard(t) case final card?)
          PreviewToken(
            card: card,
            kind: t.kind,
            enabled: !hasSection,
            creators: creators[t.name] ?? const {},
          ),
    ];
    emit(
      state.copyWith(
        preview: _withFill(
          p.copyWith(tokens: [...p.tokens, ...proposals], tokensLoading: false),
        ),
      ),
    );
  }

  // --- Jetons (FT-022) ----------------------------------------------------

  void toggleToken(CardKey key) => _updateTokens(
    (ts) => [
      for (final t in ts) t.key == key ? t.copyWith(enabled: !t.enabled) : t,
    ],
  );

  void setTokenQty(CardKey key, int qty) {
    if (qty < 1) return;
    _updateTokens(
      (ts) => [
        for (final t in ts)
          t.key == key ? t.copyWith(card: t.card.withQty(qty)) : t,
      ],
    );
  }

  void setAllTokens(bool enabled) =>
      _updateTokens((ts) => [for (final t in ts) t.copyWith(enabled: enabled)]);

  /// Recto-verso (un jeton par face) ou simple face (FT-024).
  void setTokenDuplex(bool duplex) {
    final p = state.preview;
    if (p == null) return;
    _emitTokens(p.copyWith(tokenDuplex: duplex));
  }

  /// Impose le dos de [front] (`null` : simple face). Ignoré si le recto
  /// n'est pas un jeton, si le dos est le recto lui-même, inconnu, ou déjà
  /// double face.
  void setTokenBack(CardKey front, CardKey? back) {
    final p = state.preview;
    if (p == null || p.tokens.every((t) => t.key != front)) return;
    if (back != null) {
      if (back == front) return;
      final target = p.tokens.where((t) => t.key == back).firstOrNull;
      if (target == null || target.card.dfc) return;
    }
    _emitTokens(p.copyWith(tokenPins: {...p.tokenPins, front: back}));
  }

  /// Panneau « Choisir le dos » de [front] ; ferme celui des impressions.
  void openBackPicker(CardKey front) {
    final p = state.preview;
    if (p == null || p.tokenFor(front) == null) return;
    emit(
      state.copyWith(
        preview: p.copyWith(
          backPicker: front,
          open: null,
          printings: PrintingsLoad.idle,
        ),
      ),
    );
  }

  void closeBackPicker() {
    final p = state.preview;
    if (p == null) return;
    emit(state.copyWith(preview: p.copyWith(backPicker: null)));
  }

  /// Quantité d'une tuile : les deux jetons d'une paire bougent ensemble
  /// (la tuile compte des cartes).
  void setPairQty(TokenPairing pairing, int qty) {
    if (qty < 1) return;
    final delta = qty - pairing.qty;
    if (delta == 0) return;
    final keys = {pairing.front, ?pairing.back};
    _updateTokens(
      (ts) => [
        for (final t in ts)
          keys.contains(t.key)
              ? t.copyWith(card: t.card.withQty(t.card.qty + delta))
              : t,
      ],
    );
  }

  /// FT-125 : case d'un éventail de jetons — coche ou décoche tous les
  /// exemplaires du jeton [groupId].
  void setTokenGroupEnabled(String groupId, bool enabled) => _updateTokens(
    (ts) => [
      for (final t in ts)
        t.card.groupId == groupId ? t.copyWith(enabled: enabled) : t,
    ],
  );

  /// FT-125 : compteur d'un éventail de jetons — « + » ajoute un exemplaire
  /// avec l'art du dernier, « − » retire le dernier (jamais sous 1).
  void stepTokenGroup(String groupId, int delta) {
    final p = state.preview;
    if (p == null || delta == 0) return;
    final groups = p.groupOf(groupId);
    if (groups.isEmpty || groups.any((g) => !_isToken(p, g.key))) return;
    final total = p.copyTotal(groupId);
    final next = total + delta.sign;
    if (next < 1) return;
    final slots = total >= 2
        ? p.slotsOf(groupId)
        : List.filled(total, CopyArt.of(groups.single));
    final last = slots.last;
    final owner = groups.firstWhere((g) => CopyArt.of(g) == last);
    final updated = [
      for (final g in groups)
        if (g.key != owner.key)
          g
        else if (g.qty + delta.sign > 0)
          g.withQty(g.qty + delta.sign),
    ];
    final nextSlots = delta > 0
        ? [...slots, last]
        : slots.sublist(0, slots.length - 1);
    // L'exemplaire ouvert retiré : le panneau passe au nouveau dernier.
    final ref = p.openCopyRef;
    CopyRef? copy = p.openCopy;
    var open = p.open;
    if (ref != null && ref.groupId == groupId) {
      final index = ref.index.clamp(0, next - 1);
      final art = nextSlots[index];
      open = updated.firstWhere((g) => CopyArt.of(g) == art).key;
      copy = next >= 2 ? CopyRef(groupId, index) : null;
    }
    _writeTokenGroups(
      p.copyWith(openCopy: copy),
      groups.first,
      updated,
      open: open,
      slots: nextSlots,
    );
  }

  /// Case d'une tuile : coche ou décoche tous ses jetons.
  void toggleTile(TokenPairing pairing) {
    final p = state.preview;
    if (p == null) return;
    final keys = {pairing.front, ?pairing.back};
    final allOn = p.tokens
        .where((t) => keys.contains(t.key))
        .every((t) => t.enabled);
    _updateTokens(
      (ts) => [
        for (final t in ts)
          keys.contains(t.key) ? t.copyWith(enabled: !allOn) : t,
      ],
    );
  }

  void _updateTokens(
    List<PreviewToken> Function(List<PreviewToken> tokens) update,
  ) {
    final p = state.preview;
    if (p == null) return;
    _emitTokens(p.copyWith(tokens: update(p.tokens)));
  }

  /// Toute action sur les jetons écrit la section `// Jetons` dans la
  /// decklist (section autoritaire, FT-021) : Forger imprime ce qui est à
  /// l'écran, que l'utilisateur passe ou non par « Retour ».
  @override
  void _emitTokens(PreviewState p) {
    final text = writeTokenSection(state.input.text ?? '', [
      for (final pairing in p.tokenPairings) _pairingLine(p, pairing),
    ]);
    emit(
      state.copyWith(
        input: _inputWithText(state.input, text),
        preview: _withFill(p),
      ),
    );
  }
}

/// Jetons écrits dans la decklist : quantités cumulées par impression (le
/// dos d'une paire compte aussi), un pin `recto → dos` par ligne paire.
({List<PreviewToken> tokens, Map<CardKey, CardKey?> pins, bool anyPair})
_sectionTokens(
  List<DeckEntry> entries,
  ResolveResult result,
  Map<String, Set<CardKey>> creators, {
  DesignLibrary library = const DesignLibrary([]),
  bool showsMpc = false,
}) {
  final tokens = <CardKey, PreviewToken>{};
  final pins = <CardKey, CardKey?>{};
  var anyPair = false;
  CardKey add(DeckEntry entry, ResolvedCard card) {
    // FT-113 : un jeton `[perso: <nom>]` connu est habillé de son design.
    final design = switch (entry.design) {
      final name? => library.byName(name),
      null => null,
    };
    final bound = design != null && design.identity == card.identity;
    final c = bound
        ? _previewCard(
            entry.withDesignId(design.id),
            designCard(card, design),
            entry.qty,
            print: card,
            library: library,
          )
        : switch (_mpcToken(entry, card)) {
            (final entry, final dressed) => _previewCard(
              entry,
              dressed,
              entry.qty,
              print: card,
              showsMpc: showsMpc,
            ),
            null => _previewCard(entry, card, entry.qty),
          };
    final existing = tokens[c.key];
    tokens[c.key] = existing == null
        ? PreviewToken(
            card: c,
            kind: card.kind,
            enabled: true,
            creators: creators[card.name] ?? const {},
          )
        : existing.copyWith(
            card: existing.card.withQty(existing.card.qty + entry.qty),
          );
    return c.key;
  }

  for (final e in entries) {
    final front = result.resolved[e.key];
    if (front == null || !front.kind.isExtra) continue;
    final frontKey = add(e, front);
    final backEntry = e.backAsEntry;
    if (backEntry == null) continue;
    final back = result.resolved[backEntry.key];
    if (back == null) continue;
    final backKey = add(backEntry, back);
    anyPair = true;
    pins.putIfAbsent(frontKey, () => backKey);
  }
  return (tokens: tokens.values.toList(), pins: pins, anyPair: anyPair);
}

/// FT-138 : le jeton de [entry] habillé de ses arts MPC ; `null` s'il n'en
/// porte pas. Un verso sur un jeton sans verso est ignoré.
(DeckEntry, ResolvedCard)? _mpcToken(DeckEntry entry, ResolvedCard card) {
  final back = card.faces.length > 1 ? entry.mpcBack : null;
  if (entry.mpc == null && back == null) return null;
  final bound = entry.withMpcBound(front: entry.mpc, back: back);
  return (bound, mpcCard(card, bound.key, front: entry.mpc, back: back));
}

PreviewCard? _tokenCard(ResolvedCard t) {
  final set = t.set;
  final number = t.number;
  if (set == null || number == null) return null;
  final key = CardKey('${set.toLowerCase()}-$number');
  return PreviewCard(
    key: key,
    decklistKey: key,
    originalKey: key,
    name: t.name,
    set: set,
    number: number,
    qty: 1,
    dfc: t.faces.length > 1,
    thumbnailUrl: t.thumbnailUrl,
    backThumbnailUrl: t.backThumbnailUrl,
    identity: t.identity,
    unknownFrame: t.illustration == null,
    large: t.faces,
    details: t.details,
  );
}

/// `2 Treasure (TAFR) 15 // Soldier (TMKC) 3` ou `1 Treasure (TAFR) 15` ;
/// FT-113 : `[perso: <nom>]` après le jeton qui porte un design (ou dont
/// l'image manque) ; FT-138 : puis ses arts MPC.
String _pairingLine(PreviewState p, TokenPairing pairing) {
  String suffix(PreviewCard c) {
    final design = switch (c.design?.name ?? c.missingDesign) {
      final name? => ' [perso: $name]',
      null => '',
    };
    return '$design${mpcTags(c.writtenMpc, c.writtenMpcBack)}';
  }

  final front = p.cardFor(pairing.front)!;
  final line =
      tokenLine(pairing.qty, front.name, front.set, front.number) +
      suffix(front);
  final backKey = pairing.back;
  if (backKey == null) return line;
  final back = p.cardFor(backKey)!;
  return '$line // ${back.name} (${back.set.toUpperCase()}) ${back.number}'
      '${suffix(back)}';
}

/// Les pins de jetons avec [from] renommé en [to] (FT-113).
Map<CardKey, CardKey?> _remapPins(
  Map<CardKey, CardKey?> pins,
  CardKey from,
  CardKey to,
) {
  CardKey? remap(CardKey? k) => k == from ? to : k;
  return {
    for (final MapEntry(key: k, value: v) in pins.entries)
      if (remap(k) != remap(v)) remap(k)!: remap(v),
  };
}
