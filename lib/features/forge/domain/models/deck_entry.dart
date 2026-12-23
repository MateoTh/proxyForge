import 'package:equatable/equatable.dart';

import '../file_name_slug.dart';
import '../mpc/mpc_art.dart';
import 'card_language.dart';
import 'print_settings.dart';

/// Clé d'unicité d'une carte : `<set>-<numéro>` ou `name-<slug>` en repli.
/// Résolution, cache, upscale et mise en page raisonnent tous sur cette clé.
class CardKey extends Equatable {
  const CardKey(this.value);

  final String value;

  @override
  List<Object?> get props => [value];

  @override
  String toString() => value;
}

/// Clé d'une carte qui porte un art MPC (FT-138) : l'impression et sa langue
/// ([base]), puis l'art de chaque face. Deux exemplaires au même recto et aux
/// versos différents sont deux cartes.
CardKey mpcKey(CardKey base, MpcArt? front, MpcArt? back) =>
    CardKey('mpc~${base.value}~${front?.id ?? ''}~${back?.id ?? ''}');

/// Section de la decklist où la ligne se trouve (FT-021) : le corps, ou la
/// section `// Jetons`.
enum DeckSection { main, tokens }

/// Désignation d'une carte sans quantité : le **dos** d'une paire de jetons
/// (FT-023, `2 Treasure (TAFR) 15 // Soldier (TMKC) 3`).
class CardRef extends Equatable {
  const CardRef({
    required this.name,
    this.setCode,
    this.number,
    this.design,
    this.designId,
    this.mpc,
    this.mpcBound = false,
  });

  final String name;
  final String? setCode;
  final String? number;

  /// Design perso du dos (`… // Soldier (TMKC) 3 [perso: Garde]`, FT-113).
  final String? design;

  /// Design de la bibliothèque lié au dos ; il change la [key].
  final String? designId;

  /// Art MPC Autofill du dos (FT-138), tel qu'écrit.
  final MpcArt? mpc;

  /// L'art [mpc] est lié à ses images ; il change alors la [key].
  final bool mpcBound;

  CardKey get key {
    final id = designId;
    if (id != null) return CardKey('perso-$id');
    if (mpcBound) return mpcKey(printKey, mpc, null);
    return printKey;
  }

  /// L'impression du dos, quel que soit son design.
  CardKey get printKey {
    final set = setCode;
    final num = number;
    if (set != null && num != null) return CardKey('$set-$num');
    return CardKey('name-${slug(name)}');
  }

  /// Le dos lié au design [id].
  CardRef withDesignId(String id) => CardRef(
    name: name,
    setCode: setCode,
    number: number,
    design: design,
    designId: id,
    mpc: mpc,
  );

  /// Le dos lié aux images de son art [mpc].
  CardRef withMpcBound() => CardRef(
    name: name,
    setCode: setCode,
    number: number,
    design: design,
    mpc: mpc,
    mpcBound: true,
  );

  @override
  List<Object?> get props => [
    name,
    setCode,
    number,
    design,
    designId,
    mpc,
    mpcBound,
  ];
}

/// Une ligne de decklist reconnue.
class DeckEntry extends Equatable {
  const DeckEntry({
    required this.qty,
    required this.name,
    this.setCode,
    this.number,
    this.section = DeckSection.main,
    this.back,
    this.design,
    this.designId,
    this.lang,
    this.resolvedLang,
    this.sides,
    this.mpc,
    this.mpcBack,
    this.mpcBound = false,
  });

  final int qty;
  final String name;

  /// Code d'extension en minuscules, ou `null` pour une ligne simple.
  final String? setCode;

  /// Numéro de collection brut, jamais converti en entier (`122p`, `1052★`).
  final String? number;

  /// Corps ou section `// Jetons` ; sans effet sur [key].
  final DeckSection section;

  /// Jeton imprimé au dos de chaque exemplaire (FT-023) ; `null` : la carte
  /// a son propre verso ou aucun.
  final CardRef? back;

  /// Nom du design perso de la ligne (`[perso: <nom>]`, FT-077), tel
  /// qu'écrit (espaces réduits) ; `null` sans suffixe.
  final String? design;

  /// Design de la bibliothèque lié à la ligne ; il change la [key]
  /// (`perso-<id>`) : caches, upscale et mise en page voient un fichier distinct.
  final String? designId;

  /// Langue choisie à la main (`[fr]`, FT-079) ; `null` : la ligne suit la
  /// langue préférée.
  final CardLanguage? lang;

  /// Langue de l'impression liée (FT-079) ; hors anglais, elle change la
  /// [key] (`<impression>~<code>`).
  final CardLanguage? resolvedLang;

  /// Côtés à imprimer (`[côtés: avant]`, FT-139) ; `null` : ses exemplaires
  /// suivent le réglage du deck. Sans effet sur [key].
  final TwoSidedPrint? sides;

  /// Art MPC Autofill du recto et du verso (FT-138, `[mpc: …]` et
  /// `[mpc-verso: …]`), tels qu'écrits.
  final MpcArt? mpc;
  final MpcArt? mpcBack;

  /// Ces arts sont liés à leurs images ; ils changent alors la [key].
  final bool mpcBound;

  CardKey? get backKey => back?.key;

  /// La ligne liée à son impression en [language].
  DeckEntry withResolvedLanguage(CardLanguage language) => DeckEntry(
    qty: qty,
    name: name,
    setCode: setCode,
    number: number,
    section: section,
    back: back,
    design: design,
    designId: designId,
    lang: lang,
    resolvedLang: language,
    sides: sides,
    mpc: mpc,
    mpcBack: mpcBack,
  );

  /// La ligne liée au design [id].
  DeckEntry withDesignId(String id) => DeckEntry(
    qty: qty,
    name: name,
    setCode: setCode,
    number: number,
    section: section,
    back: back,
    design: design,
    designId: id,
    lang: lang,
    resolvedLang: resolvedLang,
    sides: sides,
    mpc: mpc,
    mpcBack: mpcBack,
  );

  /// La ligne liée aux images de ses arts MPC ; [back] `null` : la carte n'a
  /// pas de verso, ou garde le sien.
  DeckEntry withMpcBound({required MpcArt? front, required MpcArt? back}) =>
      DeckEntry(
        qty: qty,
        name: name,
        setCode: setCode,
        number: number,
        section: section,
        back: this.back,
        design: design,
        lang: lang,
        resolvedLang: resolvedLang,
        sides: sides,
        mpc: front,
        mpcBack: back,
        mpcBound: true,
      );

  /// Le dos comme entrée à résoudre (même quantité, même section, son
  /// design FT-113).
  DeckEntry? get backAsEntry {
    final b = back;
    if (b == null) return null;
    return DeckEntry(
      qty: qty,
      name: b.name,
      setCode: b.setCode,
      number: b.number,
      section: section,
      design: b.design,
      designId: b.designId,
      mpc: b.mpc,
    );
  }

  /// La même ligne avec le dos [back] (FT-113 : dos lié à son design).
  DeckEntry withBack(CardRef back) => DeckEntry(
    qty: qty,
    name: name,
    setCode: setCode,
    number: number,
    section: section,
    back: back,
    design: design,
    designId: designId,
    lang: lang,
    resolvedLang: resolvedLang,
    sides: sides,
    mpc: mpc,
    mpcBack: mpcBack,
    mpcBound: mpcBound,
  );

  CardKey get key {
    final id = designId;
    if (id != null) return CardKey('perso-$id');
    return mpcBound ? mpcKey(languageKey, mpc, mpcBack) : languageKey;
  }

  /// L'impression de la ligne dans sa langue liée, sans design ni art MPC.
  CardKey get languageKey {
    final l = resolvedLang;
    return l != null && l != CardLanguage.en
        ? CardKey('${printKey.value}~${l.code}')
        : printKey;
  }

  /// L'impression de la ligne, quel que soit son design : la clé de
  /// résolution et de réécriture.
  CardKey get printKey {
    final set = setCode;
    final num = number;
    if (set != null && num != null) return CardKey('$set-$num');
    return CardKey('name-${slug(name)}');
  }

  @override
  List<Object?> get props => [
    qty,
    name,
    setCode,
    number,
    section,
    back,
    design,
    designId,
    lang,
    resolvedLang,
    sides,
    mpc,
    mpcBack,
    mpcBound,
  ];
}
