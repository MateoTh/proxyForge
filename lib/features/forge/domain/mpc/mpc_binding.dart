import 'package:equatable/equatable.dart';

import '../language_binding.dart';
import '../models/card_face.dart';
import '../models/card_language.dart';
import '../models/deck_entry.dart';
import '../models/resolved_card.dart';
import 'mpc_art.dart';

class MpcBinding extends Equatable {
  const MpcBinding({
    required this.entries,
    required this.resolved,
    required this.arts,
    required this.bases,
  });

  /// Les lignes, celles qui portent un art MPC re-clées.
  final List<DeckEntry> entries;

  /// Les cartes résolues, plus une carte par art MPC utilisé.
  final Map<CardKey, ResolvedCard> resolved;

  /// L'art de chaque face MPC ; une face absente vient de la source du jeu.
  final Map<(CardKey, FaceSide), MpcArt> arts;

  /// La carte d'origine de chaque carte MPC : sa face restée chez Scryfall
  /// garde les caches de l'impression.
  final Map<CardKey, CardKey> bases;

  @override
  List<Object?> get props => [entries, resolved, arts, bases];
}

/// Lie les lignes `[mpc: …]` à leurs images (FT-138), après la langue et Mes
/// designs. Un design perso trouvé prime ; un verso MPC sur une carte sans
/// verso est ignoré ; une ligne introuvable le reste. Le dos d'une paire de
/// jetons se lie de la même façon.
MpcBinding bindMpc(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final out = <DeckEntry>[];
  final cards = Map.of(resolved);
  final arts = <(CardKey, FaceSide), MpcArt>{};
  final bases = <CardKey, CardKey>{};

  void add(CardKey key, ResolvedCard card, MpcArt? front, MpcArt? back) {
    cards.putIfAbsent(key, () => mpcCard(card, key, front: front, back: back));
    bases[key] = card.key;
    if (front != null) arts[(key, FaceSide.front)] = front;
    if (back != null) arts[(key, FaceSide.back)] = back;
  }

  for (final e in entries) {
    var entry = e;
    final card = resolved[e.key];
    if (card != null && e.designId == null) {
      final back = card.faces.any((f) => f.side == FaceSide.back)
          ? e.mpcBack
          : null;
      if (e.mpc != null || back != null) {
        entry = e.withMpcBound(front: e.mpc, back: back);
        add(entry.key, card, e.mpc, back);
      }
    }
    final ref = entry.back;
    final refCard = ref == null ? null : resolved[ref.key];
    if (ref != null && refCard != null && ref.designId == null) {
      if (ref.mpc case final art?) {
        final bound = ref.withMpcBound();
        entry = entry.withBack(bound);
        add(bound.key, refCard, art, null);
      }
    }
    out.add(entry);
  }
  return MpcBinding(entries: out, resolved: cards, arts: arts, bases: bases);
}

/// Les replis de langue [fallbacks] encore visibles une fois les arts MPC
/// posés (FT-138) : une carte dont toutes les faces viennent de MPC n'est pas
/// « restée en anglais ».
List<LanguageFallback> visibleFallbacks(
  List<LanguageFallback> fallbacks,
  MpcBinding binding, {
  required CardLanguage preferred,
}) => [
  for (final f in fallbacks)
    if (binding.entries.any(
      (e) =>
          e.printKey == f.printKey &&
          effectiveLanguage(e, preferred) == f.language &&
          !isFullyMpc(binding.resolved[e.key]),
    ))
      f,
];

/// Toutes les faces de [card] viennent de MPC Autofill.
bool isFullyMpc(ResolvedCard? card) =>
    card != null && card.faces.every((f) => f.source == CardFace.mpc);

/// La carte [card] habillée des arts [front] et [back] ; une face sans art
/// garde son image.
ResolvedCard mpcCard(
  ResolvedCard card,
  CardKey key, {
  MpcArt? front,
  MpcArt? back,
}) => ResolvedCard(
  key: key,
  name: card.name,
  faces: [
    for (final face in card.faces)
      switch (face.side == FaceSide.front ? front : back) {
        final art? => CardFace(
          side: face.side,
          imageUrl: art.imageUrl,
          source: CardFace.mpc,
        ),
        null => face,
      },
  ],
  identity: card.identity,
  thumbnailUrl: front?.thumbnailUrl ?? card.thumbnailUrl,
  backThumbnailUrl: back?.thumbnailUrl ?? card.backThumbnailUrl,
  set: card.set,
  number: card.number,
  kind: card.kind,
  parts: card.parts,
  illustration: card.illustration,
  lang: card.lang,
  printedName: card.printedName,
  lowRes: card.lowRes,
  details: card.details,
);

/// Les arts écrits par [entries] que rien n'affiche ni n'imprime là où le jeu
/// n'a pas le catalogue (site, version de store) : chacun compte une fois. Un
/// design perso trouvé, une carte introuvable et un verso MPC sur une carte
/// sans verso n'en privent personne.
Set<String> unavailableMpc(
  Iterable<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) => {
  for (final e in entries) ...{
    if (e.designId == null)
      if (resolved[e.key] case final card?) ...{
        ?e.mpc?.id,
        if (card.faces.any((f) => f.side == FaceSide.back)) ?e.mpcBack?.id,
      },
    if (e.back case final ref? when ref.designId == null)
      if (resolved.containsKey(ref.key)) ?ref.mpc?.id,
  },
};
