import 'package:equatable/equatable.dart';

import '../../../domain/models/card_language.dart';
import '../../../domain/models/deck_entry.dart';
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
/// design.
class CopyArt extends Equatable {
  const CopyArt({
    this.print,
    this.lang,
    this.design,
    this.missing,
    this.mpc,
    this.mpcBack,
    this.keptMpc,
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

  /// Ce que l'écran montre : deux exemplaires qui ne diffèrent que par un art
  /// indisponible ont la même image.
  CopyArt get shown => keptMpc == null
      ? this
      : CopyArt(print: print, lang: lang, design: design, missing: missing);

  /// Le même art, sur un exemplaire qui garde [kept].
  CopyArt withKept(({MpcArt? front, MpcArt? back})? kept) => CopyArt(
    print: print,
    lang: lang,
    design: design,
    missing: missing,
    mpc: mpc,
    mpcBack: mpcBack,
    keptMpc: kept,
  );

  /// L'art du groupe [card].
  factory CopyArt.of(PreviewCard card) {
    if (card.design case final d?) return CopyArt(design: d.id);
    if (card.missingDesign case final name?) {
      return CopyArt(
        print: card.printKey,
        missing: name,
        mpc: card.mpc,
        mpcBack: card.mpcBack,
        keptMpc: card.keptMpc,
      );
    }
    return CopyArt(
      print: card.printKey,
      lang: card.explicitLang,
      mpc: card.mpc,
      mpcBack: card.mpcBack,
      keptMpc: card.keptMpc,
    );
  }

  /// Libellé de test et de débogage : `OTJ 272`, `OTJ 272 [fr]`,
  /// `OTJ 272 mpc:<id>`, `perso:<id>`, `manquant:<nom>`.
  String get label {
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
  ];
}

/// Catégories repliables du panneau du bas (FT-123). [mpc] (FT-138) garde son
/// propre repli, dans `MpcSection.open`.
enum ArtCategory { designs, applied, printings, mpc }
