import 'package:equatable/equatable.dart';

import '../pipeline/forge_event.dart';
import 'border_color.dart';
import 'card_details.dart';
import 'card_face.dart';
import 'deck_entry.dart';
import 'illustration_box.dart';
import 'related_part.dart';

/// Carte unique résolue : nom canonique Scryfall + faces imprimables.
class ResolvedCard extends Equatable {
  const ResolvedCard({
    required this.key,
    required this.name,
    required this.faces,
    this.identity,
    this.thumbnailUrl,
    this.backThumbnailUrl,
    this.set,
    this.number,
    this.borderColor = BorderColor.black,
    this.kind = CardKind.card,
    this.parts = const [],
    this.illustration,
    this.lang = 'en',
    this.printedName,
    this.lowRes = false,
    this.details = const CardDetails(),
  });

  final CardKey key;
  final String name;
  final List<CardFace> faces;

  /// `oracle_id` Scryfall : identifie la carte à travers toutes ses
  /// impressions (FT-008). `null` si absent de la réponse.
  final String? identity;

  /// Vignette `normal` (488×680) — racine ou première face (FT-009).
  final Uri? thumbnailUrl;

  /// Vignette `normal` du verso d'une double face (FT-064), sinon `null`.
  final Uri? backThumbnailUrl;

  /// Extension et numéro de l'impression résolue (utiles quand la decklist
  /// ne donnait qu'un nom).
  final String? set;
  final String? number;

  /// Couleur de bordure Scryfall, couleur du fond perdu à l'impression
  /// (FT-010). Absente → noir.
  final BorderColor borderColor;

  /// Carte, jeton, emblème, donjon ou aide (FT-020).
  final CardKind kind;

  /// `all_parts` Scryfall : jetons créés, emblème, donjons… (FT-020).
  final List<RelatedPart> parts;

  /// Zone de l'illustration (FT-063), `null` si le cadre n'est pas reconnu.
  final IllustrationBox? illustration;

  /// Langue de l'impression (FT-079), nom imprimé hors anglais, et image
  /// Scryfall en basse définition (`image_status: lowres`).
  final String lang;
  final String? printedName;
  final bool lowRes;

  /// Noms et artistes de face, édition, année, cadre (FT-084).
  final CardDetails details;

  /// La carte avec les images [front] (et [back] pour le verso) de [source]
  /// (FT-082) : plus basse définition. Vignettes inchangées (l'Aperçu reste
  /// sur Scryfall).
  ResolvedCard withScan({
    required Uri front,
    Uri? back,
    required String source,
  }) => ResolvedCard(
    key: key,
    name: name,
    faces: [
      for (final f in faces)
        switch ((f.side, back)) {
          (FaceSide.front, _) => CardFace(
            side: f.side,
            imageUrl: front,
            source: source,
          ),
          (FaceSide.back, final Uri b) => CardFace(
            side: f.side,
            imageUrl: b,
            source: source,
          ),
          _ => f,
        },
    ],
    identity: identity,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    set: set,
    number: number,
    borderColor: borderColor,
    kind: kind,
    parts: parts,
    illustration: illustration,
    lang: lang,
    printedName: printedName,
    details: details,
  );

  /// La même carte, fond perdu [color] (FT-112 : couleur lue sur l'image).
  ResolvedCard withBorderColor(BorderColor color) => ResolvedCard(
    key: key,
    name: name,
    faces: faces,
    identity: identity,
    thumbnailUrl: thumbnailUrl,
    backThumbnailUrl: backThumbnailUrl,
    set: set,
    number: number,
    borderColor: color,
    kind: kind,
    parts: parts,
    illustration: illustration,
    lang: lang,
    printedName: printedName,
    lowRes: lowRes,
    details: details,
  );

  @override
  List<Object?> get props => [
    key,
    name,
    faces,
    identity,
    thumbnailUrl,
    backThumbnailUrl,
    set,
    number,
    borderColor,
    kind,
    parts,
    illustration,
    lang,
    printedName,
    lowRes,
    details,
  ];
}

class ResolveResult extends Equatable {
  const ResolveResult({required this.resolved, required this.notFound});

  final Map<CardKey, ResolvedCard> resolved;

  /// Introuvables sur Scryfall **ou** trouvées sans image (FT-003 AC-5).
  final List<NotFoundCard> notFound;

  @override
  List<Object?> get props => [resolved, notFound];
}
