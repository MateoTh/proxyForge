import 'package:equatable/equatable.dart';

import 'card_details.dart';
import 'card_face.dart';
import 'deck_entry.dart';
import 'illustration_box.dart';

/// Une impression Scryfall d'une carte (une ligne de `unique=prints`,
/// multilingue).
class Printing extends Equatable {
  const Printing({
    required this.set,
    required this.setName,
    required this.number,
    required this.lang,
    required this.name,
    required this.printedName,
    required this.artist,
    required this.frameEffects,
    required this.releasedAt,
    required this.paper,
    required this.digital,
    required this.thumbnailUrl,
    required this.layout,
    this.backThumbnailUrl,
    this.borderColor,
    this.promo = false,
    this.illustration,
    this.lowRes = false,
    this.faces = const [],
    this.details = const CardDetails(),
    this.fullArt = false,
  });

  /// FT-124 : `full_art` de Scryfall (illustration agrandie) ; faux pour les
  /// autres sources.
  final bool fullArt;

  final String set;
  final String setName;
  final String number;

  /// Image Scryfall en basse définition (FT-079).
  final bool lowRes;

  final String lang;
  final String name;

  /// Nom imprimé pour les langues autres que l'anglais.
  final String? printedName;
  final String? artist;
  final List<String> frameEffects;
  final DateTime releasedAt;

  /// Existe en papier (`games` contient `paper`).
  final bool paper;
  final bool digital;
  final Uri? thumbnailUrl;

  /// Vignette du verso d'une double face (FT-064), sinon `null`.
  final Uri? backThumbnailUrl;
  final String layout;

  /// `black`, `white`, `borderless`, `silver`, `gold`.
  final String? borderColor;
  final bool promo;

  /// Zone de l'illustration (FT-063), `null` si le cadre n'est pas reconnu.
  final IllustrationBox? illustration;

  /// Images d'impression (png, sinon large) de chaque face (FT-084).
  final List<CardFace> faces;

  /// Noms et artistes de face, édition, année, cadre (FT-084).
  final CardDetails details;

  /// Imprimable et affichable : papier, pas numérique seulement, avec image.
  /// FT-118 : date d'une impression qui n'en a pas (un artwork Yu-Gi-Oh!
  /// n'a ni extension ni date) ; l'année n'est alors pas affichée.
  static final DateTime undated = DateTime.utc(1);

  /// Faux pour une impression sans date ([undated]).
  bool get dated => releasedAt != undated;

  bool get printable => paper && !digital && thumbnailUrl != null;

  CardKey get key => CardKey('$set-$number');

  /// La même impression, sans basse définition (FT-082 : Gatherer a
  /// l'image).
  Printing sharpened() => Printing(
    set: set,
    setName: setName,
    number: number,
    lang: lang,
    name: name,
    printedName: printedName,
    artist: artist,
    frameEffects: frameEffects,
    releasedAt: releasedAt,
    paper: paper,
    digital: digital,
    thumbnailUrl: thumbnailUrl,
    layout: layout,
    backThumbnailUrl: backThumbnailUrl,
    borderColor: borderColor,
    promo: promo,
    illustration: illustration,
    faces: faces,
    details: details,
    fullArt: fullArt,
  );

  @override
  List<Object?> get props => [
    set,
    setName,
    number,
    lang,
    name,
    printedName,
    artist,
    frameEffects,
    releasedAt,
    paper,
    digital,
    thumbnailUrl,
    backThumbnailUrl,
    layout,
    borderColor,
    promo,
    illustration,
    lowRes,
    faces,
    details,
    fullArt,
  ];
}

/// Une impression physique `(set, numéro)` — un artwork / cadre — avec ses
/// langues disponibles.
class ArtworkVariant extends Equatable {
  const ArtworkVariant({
    required this.set,
    required this.number,
    required this.languages,
    required this.isCurrent,
  });

  final String set;
  final String number;

  /// `lang → Printing`, dans l'ordre Scryfall.
  final Map<String, Printing> languages;

  /// Vrai pour l'impression actuellement dans la decklist.
  final bool isCurrent;

  CardKey get key => CardKey('$set-$number');

  /// L'anglais si présent, sinon la première langue.
  Printing get primary => languages['en'] ?? languages.values.first;

  /// L'impression dans la langue [lang] si elle est connue, sinon
  /// [primary] (FT-080 : vignette de la bande dans la langue du groupe).
  Printing shown(String? lang) => languages[lang] ?? primary;

  @override
  List<Object?> get props => [set, number, languages, isCurrent];
}
