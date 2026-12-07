import 'package:equatable/equatable.dart';

import '../face_extractor.dart';
import '../scryfall_card_mapper.dart';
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
  });

  /// `null` si `set` ou `collector_number` manquent.
  static Printing? fromJson(Map<String, Object?> json) {
    final set = json['set'];
    final number = json['collector_number'];
    if (set is! String || number is! String) return null;
    final games = json['games'];
    final released = json['released_at'];
    return Printing(
      set: set,
      setName: json['set_name'] as String? ?? set.toUpperCase(),
      number: number,
      lang: json['lang'] as String? ?? 'en',
      name: json['name'] as String? ?? '',
      printedName: json['printed_name'] as String?,
      artist: json['artist'] as String?,
      frameEffects: [
        if (json['frame_effects'] is List)
          for (final e in json['frame_effects'] as List)
            if (e is String) e,
      ],
      releasedAt: released is String
          ? DateTime.tryParse(released) ?? DateTime(1993)
          : DateTime(1993),
      paper: games is List && games.contains('paper'),
      digital: json['digital'] == true,
      thumbnailUrl: _thumbnail(json),
      backThumbnailUrl: ScryfallCardMapper.backThumbnailOf(json),
      layout: json['layout'] as String? ?? 'normal',
      borderColor: json['border_color'] as String?,
      promo: json['promo'] == true,
      lowRes: json['image_status'] == 'lowres',
      illustration: IllustrationBox.detect(json),
      faces: const FaceExtractor().extract(json),
      details: ScryfallCardMapper.detailsOf(json),
    );
  }

  /// `image_uris.normal`, ou celle de la première face (DFC).
  static Uri? _thumbnail(Map<String, Object?> json) {
    Uri? from(Object? uris) {
      if (uris is! Map) return null;
      final normal = uris['normal'];
      return normal is String ? Uri.parse(normal) : null;
    }

    final root = from(json['image_uris']);
    if (root != null) return root;
    final faces = json['card_faces'];
    if (faces is List && faces.isNotEmpty && faces.first is Map) {
      return from((faces.first as Map)['image_uris']);
    }
    return null;
  }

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
