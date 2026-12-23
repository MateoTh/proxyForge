import 'package:equatable/equatable.dart';

import '../../../domain/art_filters.dart';
import '../../../domain/copy_slots.dart';
import '../../../domain/design_library.dart';
import '../../../domain/language_binding.dart';
import '../../../domain/models/card_face.dart';
import '../../../domain/models/card_language.dart';
import '../../../domain/models/design.dart';
import '../../../domain/models/print_plan.dart';
import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/printing.dart';
import '../../../domain/mpc/mpc_image.dart';
import '../../../domain/ports/scan_source.dart';
import '../../../domain/print_languages.dart';
import '../../../domain/printing_catalog.dart';
import '../../../domain/token_pairer.dart';
import '../forge_state.dart';

/// Sentinelle des `copyWith` : « paramètre non fourni », distinct de `null`.
const Object _unset = Object();

class PreviewState extends Equatable {
  const PreviewState({
    required this.summary,
    this.loading = false,
    this.skeletonCount = 0,
    this.cards = const [],
    this.tokens = const [],
    this.tokensLoading = false,
    this.tokenDuplex = true,
    this.tokenPins = const {},
    this.backPicker,
    this.tokensOpen = false,
    this.warnings = const ForgeWarnings(),
    this.open,
    this.catalogs = const {},
    this.printings = PrintingsLoad.idle,
    this.printColors = false,
    this.originals = const {},
    this.undo,
    this.designs = const DesignLibrary([]),
    this.crop,
    this.notice,
    this.preferredLanguage = CardLanguage.en,
    this.languageFallbacks = const [],
    this.fallbacksOpen = false,
    this.languageProgress,
    this.printLanguages = const {},
    this.printLanguagesFailed = const {},
    this.languagePrintings = const {},
    this.sharp = const {},
    this.scans = const {},
    this.flipped = const {},
    this.zoom,
    this.copySlots = const {},
    this.openCopy,
    this.flippedCopies = const {},
    this.filters = ArtFilters.none,
    this.fill,
    this.mpc,
  });

  final RunSummary summary;
  final bool loading;

  /// Squelettes pendant la résolution : une par carte unique parsée.
  final int skeletonCount;
  final List<PreviewCard> cards;

  /// Jetons, emblèmes et donjons (FT-022) : ceux de la section `// Jetons`
  /// d'abord, puis les propositions détectées.
  final List<PreviewToken> tokens;

  /// Détection et résolution des jetons en cours (les cartes sont déjà là).
  final bool tokensLoading;

  /// Jetons imprimés recto-verso, un par face (FT-024) ; défaut oui.
  final bool tokenDuplex;

  /// Dos choisis par l'utilisateur : `recto → dos` (`null` : simple face).
  final Map<CardKey, CardKey?> tokenPins;

  /// Recto dont le panneau « Choisir le dos » est ouvert ; exclusif du
  /// panneau d'impressions ([open]).
  final CardKey? backPicker;

  /// Écran Jetons mobile ouvert (FT-048) : sous-écran de l'Aperçu.
  final bool tokensOpen;
  final ForgeWarnings warnings;

  /// Carte ou jeton dont le panneau d'impressions est ouvert.
  final CardKey? open;

  /// Mémo des impressions par `oracle_id` (toutes, brutes) — la session.
  final Map<String, List<Printing>> catalogs;
  final PrintingsLoad printings;

  /// Vignettes en couleurs d'impression (FT-060) ; désactivé par défaut.
  final bool printColors;

  /// Composition `{impression → qté}` de chaque carte au chargement
  /// (FT-065), par [PreviewCard.groupId] : une carte est modifiée quand la
  /// sienne a changé.
  final Map<String, Map<CardKey, int>> originals;

  /// Dernière fusion ou dernier regroupement, annulable (FT-065).
  final PreviewUndo? undo;

  /// Mes designs (FT-077), chargés à l'ouverture de l'Aperçu.
  final DesignLibrary designs;

  /// Cadrage en cours (FT-077) ; `null` : pas de dialogue.
  final CropSession? crop;

  /// Dernier message d'erreur de Mes designs ; effacé à l'action suivante.
  final DesignNotice? notice;

  /// Langue préférée au moment de la construction (FT-079).
  final CardLanguage preferredLanguage;

  /// Lignes restées en anglais faute d'impression dans leur langue.
  final List<LanguageFallback> languageFallbacks;

  /// Liste « Restées en anglais » dépliée.
  final bool fallbacksOpen;

  /// Recherche des impressions localisées en cours (« Français 34 / 83 »).
  final LanguageProgress? languageProgress;

  /// Langues de chaque impression ouverte (FT-080), par clé d'impression ;
  /// mémo de session.
  final Map<CardKey, List<PrintLanguage>> printLanguages;

  /// Impressions dont la recherche des langues a échoué (« Réessayer »).
  final Set<CardKey> printLanguagesFailed;

  /// Impressions d'une carte dans une langue (FT-080), clé
  /// [languageKey] ; mémo de session.
  final Map<String, List<Printing>> languagePrintings;

  static String languageKey(String identity, CardLanguage language) =>
      '$identity/${language.code}';

  /// Impressions × langues dont Gatherer a l'image (FT-082), clé
  /// [sharpKey] : leur « basse déf. » n'est plus montré. Mémo de session.
  final Set<String> sharp;

  static String sharpKey(String set, String number, String lang) =>
      '${set.toLowerCase()}-$number~$lang';

  bool isSharp(String set, String number, String lang) =>
      sharp.contains(sharpKey(set, number, lang));

  /// Scans Gatherer des clés de [sharp] (FT-084) : la vue grande carte
  /// montre l'image que le PDF imprimera.
  final Map<String, Scan> scans;

  /// Tuiles retournées sur leur verso (FT-064, partagé avec la vue grande
  /// carte depuis FT-084) ; sans effet sur la decklist ni le PDF.
  final Set<CardKey> flipped;

  /// Vue grande carte ouverte (FT-084) ; `null` : fermée.
  final ZoomSession? zoom;

  /// Places des exemplaires (FT-122), par [PreviewCard.groupId] : l'art de
  /// chaque exemplaire dans l'ordre de l'éventail. Lues par [slotsOf], qui
  /// les réconcilie avec les groupes.
  final Map<String, List<CopyArt>> copySlots;

  /// Exemplaire ouvert (FT-122) ; `null` : aucun, ou une carte ouverte en
  /// entier (jeton, mobile).
  final CopyRef? openCopy;

  /// Exemplaires retournés sur leur verso (FT-122).
  final Set<CopyRef> flippedCopies;

  /// FT-124 : filtres de « Impressions » ; gardés pour les exemplaires de la
  /// carte ouverte, remis à zéro pour une autre carte.
  final ArtFilters filters;

  /// FT-134 : remplissage des planches selon le plan réel (FT-017), même
  /// quand la dernière est pleine (`free == 0`) : le pied de l'Aperçu
  /// (« 22 cartes · 3 planches · 5 emplacements libres »). `null` avant le
  /// premier calcul.
  final SheetFill? fill;

  /// FT-138 : la section « MPC Autofill » de la carte ouverte ; `null` :
  /// aucune carte ouverte, ou un jeu (ou une plateforme) sans ce catalogue.
  final MpcSection? mpc;

  /// Les images reçues pour la face montrée, dans l'ordre du catalogue.
  List<MpcImage> get mpcImages => mpcImagesOf(mpc?.face ?? FaceSide.front);

  List<MpcImage> mpcImagesOf(FaceSide face) {
    final names = openCard?.mpcNames;
    if (names == null) return const [];
    final name = face == FaceSide.front ? names.first : names.last;
    return mpc?.results[name] ?? const [];
  }

  /// Les mêmes, filtrées et triées.
  List<MpcImage> get mpcShown => mpc?.filters.apply(mpcImages) ?? const [];

  /// FT-134 (Q3) : « Retirer du deck » est possible sauf pour la seule
  /// carte du deck (jetons non comptés) ; jamais pour un jeton.
  bool canRemoveCard(String groupId) =>
      groupOf(groupId).isNotEmpty &&
      !groupOf(groupId).any((g) => tokenFor(g.key) != null) &&
      cards.any((c) => c.groupId != groupId);

  /// FT-124 : les impressions affichées (filtrées) de la carte ouverte.
  List<ArtworkVariant>? get shownPrintings {
    final variants = openVariants;
    if (variants == null || openCard == null) return variants;
    // FT-125 : un jeton est filtré comme une carte.
    return filters.apply(variants);
  }

  /// Arts des exemplaires de [groupId] dans l'ordre de l'éventail ; vide
  /// pour une carte à 1 exemplaire (FT-122 ; FT-125 : jetons compris).
  List<CopyArt> slotsOf(String groupId) {
    final groups = groupOf(groupId);
    if (groups.isEmpty) return const [];
    final lines = copyArts(groups);
    if (lines.fold(0, (sum, l) => sum + l.qty) < 2) return const [];
    return CopySlots.reconcile(copySlots[groupId] ?? const [], lines);
  }

  /// Les arts des groupes [groups] et leur nombre d'exemplaires, dans
  /// l'ordre des groupes (deux groupes du même art s'additionnent).
  static List<CopyCount<CopyArt>> copyArts(List<PreviewCard> groups) {
    final counts = <CopyArt, int>{};
    for (final g in groups) {
      final art = CopyArt.of(g);
      counts[art] = (counts[art] ?? 0) + g.qty;
    }
    return [for (final e in counts.entries) CopyCount(e.key, e.value)];
  }

  /// Le groupe de [groupId] qui porte [art].
  PreviewCard? groupForArt(String groupId, CopyArt art) {
    for (final g in groupOf(groupId)) {
      if (CopyArt.of(g) == art) return g;
    }
    return null;
  }

  /// Le premier groupe de [groupId] qui montre l'image d'[art].
  PreviewCard? groupShowing(String groupId, CopyArt art) {
    for (final g in groupOf(groupId)) {
      if (CopyArt.of(g).sameImage(art)) return g;
    }
    return null;
  }

  /// Nombre d'exemplaires de la carte [groupId].
  int copyTotal(String groupId) =>
      groupOf(groupId).fold(0, (sum, g) => sum + g.qty);

  /// Tous les exemplaires de [groupId] ont la même image et les mêmes côtés à
  /// imprimer.
  bool allCopiesSame(String groupId) =>
      {for (final g in groupOf(groupId)) CopyArt.of(g).withKept(null)}.length <=
      1;

  /// Tous les exemplaires de [groupId] ont la même image, côtés à imprimer
  /// (FT-139) mis à part.
  bool allCopiesSameArt(String groupId) =>
      {for (final g in groupOf(groupId)) CopyArt.of(g).image}.length <= 1;

  bool isCopyFlipped(CopyRef ref) => flippedCopies.contains(ref);

  /// Exemplaire ouvert, si le panneau est ouvert sur l'un d'eux.
  CopyRef? get openCopyRef => open == null ? null : openCopy;

  /// FT-123 : « Déjà appliqués » — les arts des autres exemplaires de la
  /// carte ouverte, différents de celui de l'exemplaire ouvert, avec leur
  /// nombre, dans l'ordre des places.
  List<CopyCount<CopyArt>> get appliedArts {
    final ref = openCopyRef;
    final card = openCard;
    if (ref == null || card == null) return const [];
    final slots = slotsOf(card.groupId);
    if (ref.index >= slots.length) return const [];
    // Une image une seule fois, quels que soient l'art indisponible gardé
    // (FT-138) et les côtés à imprimer (FT-139).
    return CopySlots.others([for (final a in slots) a.image], ref.index);
  }

  /// Tuiles agrandissables, dans l'ordre de la grille : une vignette et pas
  /// de design manquant (FT-084, ← →).
  List<CardKey> get zoomStops {
    final seen = <(String, CardKey)>{};
    return [
      for (final c in cards)
        if (c.thumbnailUrl != null && c.missingDesign == null)
          // FT-139 : deux groupes de la même image, un seul arrêt.
          if (seen.add((c.groupId, c.artKey))) c.key,
    ];
  }

  /// L'arrêt qui montre l'image du groupe [key] ; `null` : pas agrandissable.
  CardKey? zoomStopFor(CardKey key) {
    final card = cardFor(key);
    if (card == null) return null;
    for (final stop in zoomStops) {
      final c = cardFor(stop)!;
      if (c.groupId == card.groupId && c.artKey == card.artKey) return stop;
    }
    return null;
  }

  /// Carte montrée par la vue en mode cartes, ou carte ouverte en mode
  /// impressions.
  PreviewCard? get zoomCard {
    final z = zoom;
    return z == null ? null : cardFor(z.card);
  }

  /// Arrêts de ← → en mode impressions : la bande, dans son ordre, sans
  /// séparateur ni design (FT-084).
  List<ArtworkVariant> get zoomPrintings {
    final card = openCard;
    final variants = openVariants;
    if (card == null || variants == null) return const [];
    // FT-123 : l'ordre du catalogue (« Impressions ») ; FT-124 : filtré ;
    // FT-125 : un jeton aussi.
    return filters.apply(variants);
  }

  /// Variante montrée par la vue en mode impressions.
  ArtworkVariant? get zoomVariant {
    final key = zoom?.variant;
    if (key == null) return null;
    for (final v in zoomPrintings) {
      if (v.key == key) return v;
    }
    return null;
  }

  /// Arrêts de ← → en mode MPC (FT-138) : les vignettes déjà montrées.
  List<MpcImage> get zoomMpcImages =>
      mpcShown.take(mpc?.limit ?? 0).toList(growable: false);

  /// Image montrée par la vue en mode MPC.
  MpcImage? get zoomMpc {
    final id = zoom?.image;
    if (id == null) return null;
    return zoomMpcImages.where((i) => i.id == id).firstOrNull;
  }

  /// Tuiles retombées en anglais.
  int get fallbackCount => cards.where((c) => c.fallback).length;

  bool _isToken(PreviewCard card) => tokens.any((t) => t.key == card.key);

  /// Langue du groupe ouvert (FT-080) : son suffixe, sinon la langue
  /// préférée ; `null` pour un jeton (toujours en anglais).
  CardLanguage? get openLanguage {
    final card = openCard;
    if (card == null || _isToken(card)) return null;
    return card.explicitLang ?? preferredLanguage;
  }

  /// La langue du groupe ouvert est choisie à la main (`[xx]`).
  bool get openLanguageChosen => openCard?.explicitLang != null;

  /// Langues de l'impression du groupe ouvert ; `null` tant qu'inconnues.
  List<PrintLanguage>? get openPrintLanguages {
    final card = openCard;
    final langs = card == null ? null : printLanguages[card.printKey];
    if (card == null || langs == null) return langs;
    // FT-082 : une langue que Gatherer a n'est plus en basse définition.
    return [
      for (final l in langs)
        l.lowRes && isSharp(card.set, card.number, l.language.code)
            ? PrintLanguage(l.language, lowRes: false)
            : l,
    ];
  }

  /// La recherche des langues de l'impression ouverte a échoué.
  bool get openLanguagesFailed {
    final card = openCard;
    return card != null && printLanguagesFailed.contains(card.printKey);
  }

  /// L'impression ouverte n'existe qu'en anglais (sélecteur désactivé).
  bool get openOnlyEnglish {
    final langs = openPrintLanguages;
    return langs != null && langs.every((l) => l.language == CardLanguage.en);
  }

  /// [v] existe-t-elle dans la langue du groupe ouvert ? `null` : langue
  /// anglaise, jeton, ou recherche pas (encore) faite.
  bool? inLanguage(ArtworkVariant v) {
    final lang = openLanguage;
    final oracle = openCard?.identity;
    if (lang == null || lang == CardLanguage.en || oracle == null) return null;
    final prints = languagePrintings[languageKey(oracle, lang)];
    if (prints == null) return null;
    return prints.any((p) => p.key == v.key);
  }

  /// Code de la plus récente autre impression de [card] dans sa langue
  /// voulue (« MID 122 ») ; `null` si aucune ou pas encore cherchée.
  String? alternativeFor(PreviewCard card) {
    final lang = card.explicitLang ?? preferredLanguage;
    final oracle = card.identity;
    if (lang == CardLanguage.en || oracle == null) return null;
    final prints = languagePrintings[languageKey(oracle, lang)];
    final other = prints
        ?.where((p) => p.printable && p.key != card.printKey)
        .firstOrNull;
    return other == null ? null : '${other.set.toUpperCase()} ${other.number}';
  }

  /// Designs proposés pour une carte, du plus récent au plus ancien.
  List<Design> designsFor(String? identity) => designs.forCard(identity);

  /// Nombre de l'indicateur de grille : 0 quand le groupe porte un design.
  int designCount(PreviewCard card) =>
      card.design == null ? designsFor(card.identity).length : 0;

  /// Les avertissements de l'Aperçu, avec les arts MPC que le jeu n'a pas ici
  /// (FT-138, H2) : comptés sur les cartes à l'écran, ils suivent le deck.
  ForgeWarnings get shownWarnings => warnings.copyWith(
    mpcUnavailable: {
      for (final c in [
        ...cards,
        for (final t in tokens)
          if (t.enabled) t.card,
      ])
        if (c.keptMpc case (:final front, :final back)
            when c.design == null) ...{
          ?front?.id,
          ?back?.id,
        },
    }.length,
  );

  /// Tuiles dont l'image perso manque (FT-113 : jetons compris).
  int get missingDesignCount => [
    ...cards,
    for (final t in tokens) t.card,
  ].where((c) => c.missingDesign != null).length;

  /// La première carte, sinon le premier jeton (FT-113), dont l'image perso
  /// manque.
  PreviewCard? get firstMissingDesign =>
      cards.where((c) => c.missingDesign != null).firstOrNull ??
      tokens
          .map((t) => t.card)
          .where((c) => c.missingDesign != null)
          .firstOrNull;

  /// Exemplaires du deck ouvert qui portent [design] (FT-113 : jetons
  /// compris).
  int designUsage(Design design) => [
    ...cards,
    for (final t in tokens) t.card,
  ].where((c) => c.design?.id == design.id).fold(0, (sum, c) => sum + c.qty);

  /// Exemplaires visés par le prochain choix d'impression : FT-122, un
  /// exemplaire ouvert ne change que lui ; une carte ouverte en entier (un
  /// seul exemplaire), tout son groupe. FT-126 : plus de compteur.
  int get applyTo => openCopyRef != null ? 1 : (openCard?.qty ?? 1);

  /// Groupes de la carte [groupId], dans l'ordre de la grille ; FT-125 : ou
  /// les arts du jeton [groupId], dans l'ordre de la section.
  List<PreviewCard> groupOf(String groupId) => [
    for (final c in cards)
      if (c.groupId == groupId) c,
    for (final t in tokens)
      if (t.card.groupId == groupId) t.card,
  ];

  bool isSplit(String groupId) => groupOf(groupId).length > 1;

  int get modifiedCount {
    final seen = <String>{};
    var count = 0;
    for (final c in cards) {
      if (!seen.add(c.groupId)) continue;
      if (cardModified(c.groupId)) count++;
    }
    return count + tokens.where((t) => t.card.modified).length;
  }

  /// La carte [groupId] diffère de la decklist d'origine (FT-065 ; FT-122 :
  /// point « modifiée » de l'éventail).
  bool cardModified(String groupId) {
    final original = originals[groupId];
    final groups = groupOf(groupId);
    return original == null
        ? groups.any((g) => g.modified)
        : !_sameComposition(original, groups);
  }

  static bool _sameComposition(
    Map<CardKey, int> original,
    List<PreviewCard> groups,
  ) {
    // FT-139 : des côtés à part ne changent pas la carte (DC5).
    final now = compositionOf(groups);
    return original.length == now.length &&
        now.entries.every((e) => original[e.key] == e.value);
  }

  /// `{art → qté}` des groupes [groups] d'une carte (FT-065).
  static Map<CardKey, int> compositionOf(Iterable<PreviewCard> groups) {
    final out = <CardKey, int>{};
    for (final g in groups) {
      out.update(g.artKey, (q) => q + g.qty, ifAbsent: () => g.qty);
    }
    return out;
  }

  /// Exemplaires de jetons cochés.
  int get tokenCount =>
      tokens.where((t) => t.enabled).fold(0, (sum, t) => sum + t.card.qty);

  /// Cartes à produire pour les jetons cochés : paires (FT-023) selon les
  /// pins puis l'automatique en recto-verso, une par jeton en simple face.
  List<TokenPairing> get tokenPairings {
    final enabled = tokens.where((t) => t.enabled).toList();
    if (!tokenDuplex) {
      return [
        for (final t in enabled)
          TokenPairing(front: t.key, back: null, qty: t.card.qty),
      ];
    }
    return pairTokens([
      for (final t in enabled)
        PairableToken(
          key: t.key,
          qty: t.card.qty,
          kind: t.kind,
          dfc: t.card.dfc,
          creators: t.creators,
        ),
    ], pinned: tokenPins);
  }

  /// Cartes recto-verso (deux jetons) parmi les jetons cochés.
  int get tokenPairCount => tokenPairings
      .where((p) => p.back != null)
      .fold(0, (sum, p) => sum + p.qty);

  /// La carte qui représente [front] : sa paire si elle en a une, sinon son
  /// exemplaire seul ; `null` si le jeton n'est pas coché.
  TokenPairing? primaryPairing(CardKey front) {
    final own = tokenPairings.where((p) => p.front == front).toList();
    if (own.isEmpty) return null;
    return own.firstWhere((p) => p.back != null, orElse: () => own.first);
  }

  PreviewToken? tokenFor(CardKey key) {
    for (final t in tokens) {
      if (t.key == key) return t;
    }
    return null;
  }

  /// Dos possibles pour [front] : les jetons cochés, sauf lui-même et les
  /// jetons déjà double face ; le dos courant est `selected`, un jeton déjà
  /// au dos d'un autre porte le nom de ce recto.
  List<BackChoice> backChoices(CardKey front) {
    final pairings = tokenPairings;
    final current = primaryPairing(front)?.back;
    return [
      for (final t in tokens)
        if (t.enabled && t.key != front && !t.card.dfc)
          BackChoice(
            token: t,
            selected: t.key == current,
            // Le dos courant n'est pas « déjà utilisé » : il est sélectionné.
            busyWith: t.key == current
                ? null
                : switch (pairings.where((p) => p.back == t.key).firstOrNull) {
                    null => null,
                    final p => cardFor(p.front)?.name,
                  },
          ),
    ];
  }

  /// Carte ou jeton portant [key].
  PreviewCard? cardFor(CardKey key) {
    for (final c in cards) {
      if (c.key == key) return c;
    }
    for (final t in tokens) {
      if (t.key == key) return t.card;
    }
    return null;
  }

  PreviewCard? get openCard => open == null ? null : cardFor(open!);

  /// Variantes de la carte ouverte, la courante marquée.
  List<ArtworkVariant>? get openVariants {
    final card = openCard;
    final oracle = card?.identity;
    if (card == null || oracle == null) return null;
    final raw = catalogs[oracle];
    if (raw == null) return null;
    final lang = openLanguage;
    return PrintingCatalog.build(
      raw,
      current: card.variantKey,
      localized: lang == null || lang == CardLanguage.en
          ? const []
          : [
              // FT-082 : une impression que Gatherer a n'est plus en basse
              // définition.
              for (final p
                  in languagePrintings[languageKey(oracle, lang)] ??
                      const <Printing>[])
                p.lowRes && isSharp(p.set, p.number, p.lang)
                    ? p.sharpened()
                    : p,
            ],
    );
  }

  PreviewState copyWith({
    RunSummary? summary,
    bool? loading,
    int? skeletonCount,
    List<PreviewCard>? cards,
    List<PreviewToken>? tokens,
    bool? tokensLoading,
    bool? tokenDuplex,
    Map<CardKey, CardKey?>? tokenPins,
    Object? backPicker = _unset,
    bool? tokensOpen,
    ForgeWarnings? warnings,
    Object? open = _unset,
    Map<String, List<Printing>>? catalogs,
    PrintingsLoad? printings,
    bool? printColors,
    Map<String, Map<CardKey, int>>? originals,
    Object? undo = _unset,
    DesignLibrary? designs,
    Object? crop = _unset,
    Object? notice = _unset,
    CardLanguage? preferredLanguage,
    List<LanguageFallback>? languageFallbacks,
    bool? fallbacksOpen,
    Object? languageProgress = _unset,
    Map<CardKey, List<PrintLanguage>>? printLanguages,
    Set<CardKey>? printLanguagesFailed,
    Map<String, List<Printing>>? languagePrintings,
    Set<String>? sharp,
    Map<String, Scan>? scans,
    Set<CardKey>? flipped,
    Object? zoom = _unset,
    Map<String, List<CopyArt>>? copySlots,
    Object? openCopy = _unset,
    Set<CopyRef>? flippedCopies,
    ArtFilters? filters,
    Object? fill = _unset,
    Object? mpc = _unset,
  }) {
    return PreviewState(
      summary: summary ?? this.summary,
      loading: loading ?? this.loading,
      skeletonCount: skeletonCount ?? this.skeletonCount,
      cards: cards ?? this.cards,
      tokens: tokens ?? this.tokens,
      tokensLoading: tokensLoading ?? this.tokensLoading,
      tokenDuplex: tokenDuplex ?? this.tokenDuplex,
      tokenPins: tokenPins ?? this.tokenPins,
      backPicker: backPicker == _unset
          ? this.backPicker
          : backPicker as CardKey?,
      tokensOpen: tokensOpen ?? this.tokensOpen,
      warnings: warnings ?? this.warnings,
      open: open == _unset ? this.open : open as CardKey?,
      catalogs: catalogs ?? this.catalogs,
      printings: printings ?? this.printings,
      printColors: printColors ?? this.printColors,
      originals: originals ?? this.originals,
      undo: undo == _unset ? this.undo : undo as PreviewUndo?,
      designs: designs ?? this.designs,
      crop: crop == _unset ? this.crop : crop as CropSession?,
      notice: notice == _unset ? this.notice : notice as DesignNotice?,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      languageFallbacks: languageFallbacks ?? this.languageFallbacks,
      fallbacksOpen: fallbacksOpen ?? this.fallbacksOpen,
      languageProgress: languageProgress == _unset
          ? this.languageProgress
          : languageProgress as LanguageProgress?,
      printLanguages: printLanguages ?? this.printLanguages,
      printLanguagesFailed: printLanguagesFailed ?? this.printLanguagesFailed,
      languagePrintings: languagePrintings ?? this.languagePrintings,
      sharp: sharp ?? this.sharp,
      scans: scans ?? this.scans,
      flipped: flipped ?? this.flipped,
      zoom: identical(zoom, _unset) ? this.zoom : zoom as ZoomSession?,
      copySlots: copySlots ?? this.copySlots,
      openCopy: identical(openCopy, _unset)
          ? this.openCopy
          : openCopy as CopyRef?,
      flippedCopies: flippedCopies ?? this.flippedCopies,
      filters: filters ?? this.filters,
      fill: fill == _unset ? this.fill : fill as SheetFill?,
      mpc: identical(mpc, _unset) ? this.mpc : mpc as MpcSection?,
    );
  }

  @override
  List<Object?> get props => [
    summary,
    loading,
    skeletonCount,
    cards,
    tokens,
    tokensLoading,
    tokenDuplex,
    tokenPins,
    backPicker,
    tokensOpen,
    warnings,
    open,
    catalogs,
    printings,
    printColors,
    originals,
    undo,
    designs,
    crop,
    notice,
    preferredLanguage,
    languageFallbacks,
    fallbacksOpen,
    languageProgress,
    printLanguages,
    printLanguagesFailed,
    languagePrintings,
    sharp,
    scans,
    flipped,
    zoom,
    copySlots,
    openCopy,
    flippedCopies,
    filters,
    fill,
    mpc,
  ];
}

/// Avancement de la recherche des impressions localisées (FT-079) : une
/// requête Scryfall par impression × langue.
class LanguageProgress extends Equatable {
  const LanguageProgress({
    required this.language,
    required this.done,
    required this.total,
  });

  final CardLanguage language;
  final int done;
  final int total;

  @override
  List<Object?> get props => [language, done, total];
}
