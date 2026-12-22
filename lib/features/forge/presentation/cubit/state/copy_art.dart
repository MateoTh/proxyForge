import 'package:equatable/equatable.dart';

import '../../../domain/models/card_language.dart';
import '../../../domain/models/deck_entry.dart';
import '../../../domain/models/print_settings.dart';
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
/// l'Aperçu est reconstruit — impression et langue choisie, ou design, et
/// côtés à imprimer (FT-139).
class CopyArt extends Equatable {
  const CopyArt({this.print, this.lang, this.design, this.missing, this.sides});

  /// Impression `set-numéro` (sans langue) ; `null` pour un design.
  final CardKey? print;

  /// Langue choisie à la main (`[xx]`) ; `null` : la préférence.
  final CardLanguage? lang;

  /// Id du design perso porté.
  final String? design;

  /// Nom d'un design manquant (`[perso: nom]` sans image).
  final String? missing;

  /// Côtés à imprimer de l'exemplaire (FT-139) ; `null` : le réglage.
  final TwoSidedPrint? sides;

  /// Le même art, côtés [value].
  CopyArt withSides(TwoSidedPrint? value) => CopyArt(
    print: print,
    lang: lang,
    design: design,
    missing: missing,
    sides: value,
  );

  /// Même image que [other], quels que soient leurs côtés à imprimer.
  bool sameArt(CopyArt other) => withSides(null) == other.withSides(null);

  /// L'art du groupe [card].
  factory CopyArt.of(PreviewCard card) {
    final sides = card.sides;
    if (card.design case final d?) return CopyArt(design: d.id, sides: sides);
    if (card.missingDesign case final name?) {
      return CopyArt(print: card.printKey, missing: name, sides: sides);
    }
    return CopyArt(print: card.printKey, lang: card.explicitLang, sides: sides);
  }

  /// Libellé de test et de débogage : `OTJ 272`, `OTJ 272 [fr]`,
  /// `perso:<id>`, `manquant:<nom>`, suivi de `#back` avec une exception.
  String get label => sides == null ? _label : '$_label#${sides!.name}';

  String get _label {
    if (design case final id?) return 'perso:$id';
    if (missing case final name?) return 'manquant:$name';
    final value = print?.value ?? '';
    final dash = value.indexOf('-');
    final code = dash < 0
        ? value.toUpperCase()
        : '${value.substring(0, dash).toUpperCase()} ${value.substring(dash + 1)}';
    return lang == null ? code : '$code [${lang!.code}]';
  }

  @override
  List<Object?> get props => [print, lang, design, missing, sides];
}

/// Catégories repliables du panneau du bas (FT-123).
enum ArtCategory { designs, applied, printings }
