import 'package:equatable/equatable.dart';

import '../pipeline/forge_event.dart';
import 'border_color.dart';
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
    this.oracleId,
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
  });

  final CardKey key;
  final String name;
  final List<CardFace> faces;

  /// `oracle_id` Scryfall : identifie la carte à travers toutes ses
  /// impressions (FT-008). `null` si absent de la réponse.
  final String? oracleId;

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

  /// La carte avec la face avant nette [url] de [source] (FT-082) : plus
  /// basse définition. Vignettes inchangées (l'Aperçu reste sur Scryfall).
  ResolvedCard withFrontScan(Uri url, {required String source}) => ResolvedCard(
    key: key,
    name: name,
    faces: [
      for (final f in faces)
        f.side == FaceSide.front
            ? CardFace(side: f.side, imageUrl: url, source: source)
            : f,
    ],
    oracleId: oracleId,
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
  );

  @override
  List<Object?> get props => [
    key,
    name,
    faces,
    oracleId,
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
