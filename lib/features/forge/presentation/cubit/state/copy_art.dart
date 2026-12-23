import 'package:equatable/equatable.dart';

import '../../../domain/models/card_language.dart';
import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/print_settings.dart';
import '../../../domain/mpc/mpc_art.dart';
import '../forge_state.dart';
import 'preview_card.dart';

/// Un exemplaire d'une carte (FT-122) : la carte ([PreviewCard.groupId])
/// et sa place dans l'éventail, à partir de 0.
class CopyRef extends Equatable {
  const CopyRef(this.groupId, this.index);

  final String groupId;
  final int index;

  @override
  List<Object?> get props => [groupId, index];
}

/// Art d'un exemplaire (FT-122) : la signature d'un groupe, stable quand
/// l'Aperçu est reconstruit — impression, langue choisie et arts MPC, ou
/// design, et côtés à imprimer (FT-139).
class CopyArt extends Equatable {
  const CopyArt({
    this.print,
    this.lang,
    this.design,
    this.missing,
    this.mpc,
    this.mpcBack,
    this.keptMpc,
    this.sides,
  });

  /// Impression `set-numéro` (sans langue) ; `null` pour un design.
  final CardKey? print;

  /// Langue choisie à la main (`[xx]`) ; `null` : la préférence.
  final CardLanguage? lang;

  /// Id du design perso porté.
  final String? design;

  /// Nom d'un design manquant (`[perso: nom]` sans image).
  final String? missing;

  /// Arts MPC Autofill du recto et du verso (FT-138).
  final MpcArt? mpc;
  final MpcArt? mpcBack;

  /// Arts de la ligne que le jeu n'a pas ici ([PreviewCard.keptMpc]) : rien
  /// ne les montre, mais l'exemplaire garde les siens.
  final ({MpcArt? front, MpcArt? back})? keptMpc;

  /// Côtés à imprimer de l'exemplaire (FT-139) ; `null` : le réglage.
  final TwoSidedPrint? sides;

  /// L'image seule, celle que l'écran montre : sans l'art indisponible que
  /// l'exemplaire garde (FT-138), ni ses côtés à imprimer (FT-139).
  CopyArt get image => withKept(null).withSides(null);

  /// Même image que [other].
  bool sameImage(CopyArt other) => image == other.image;

  /// Le même art, sur un exemplaire qui garde [kept].
  CopyArt withKept(({MpcArt? front, MpcArt? back})? kept) => CopyArt(
    print: print,
    lang: lang,
    design: design,
    missing: missing,
    mpc: mpc,
    mpcBack: mpcBack,
    keptMpc: kept,
    sides: sides,
  );

  /// Le même art, côtés [value].
  CopyArt withSides(TwoSidedPrint? value) => CopyArt(
    print: print,
    lang: lang,
    design: design,
    missing: missing,
    mpc: mpc,
    mpcBack: mpcBack,
    keptMpc: keptMpc,
    sides: value,
  );

  /// L'art du groupe [card].
  factory CopyArt.of(PreviewCard card) {
    final sides = card.sides;
    if (card.design case final d?) return CopyArt(design: d.id, sides: sides);
    if (card.missingDesign case final name?) {
      return CopyArt(
        print: card.printKey,
        missing: name,
        mpc: card.mpc,
        mpcBack: card.mpcBack,
        keptMpc: card.keptMpc,
        sides: sides,
      );
    }
    return CopyArt(
      print: card.printKey,
      lang: card.explicitLang,
      mpc: card.mpc,
      mpcBack: card.mpcBack,
      keptMpc: card.keptMpc,
      sides: sides,
    );
  }

  /// Libellé de test et de débogage : `OTJ 272`, `OTJ 272 [fr]`,
  /// `OTJ 272 mpc:<id>`, `perso:<id>`, `manquant:<nom>`, suivi de `#back`
  /// avec des côtés choisis.
  String get label => sides == null ? _label : '$_label#${sides!.name}';

  String get _label {
    if (design case final id?) return 'perso:$id';
    if (missing case final name?) return 'manquant:$name';
    final value = print?.value ?? '';
    final dash = value.indexOf('-');
    final code = dash < 0
        ? value.toUpperCase()
        : '${value.substring(0, dash).toUpperCase()} ${value.substring(dash + 1)}';
    return [
      code,
      if (lang case final l?) '[${l.code}]',
      if (mpc case final art?) 'mpc:${art.id}',
      if (mpcBack case final art?) 'mpc-verso:${art.id}',
    ].join(' ');
  }

  @override
  List<Object?> get props => [
    print,
    lang,
    design,
    missing,
    mpc,
    mpcBack,
    keptMpc,
    sides,
  ];
}

/// Catégories repliables du panneau du bas (FT-123). [mpc] (FT-138) garde son
/// propre repli, dans `MpcSection.open`.
enum ArtCategory { designs, applied, printings, mpc }
