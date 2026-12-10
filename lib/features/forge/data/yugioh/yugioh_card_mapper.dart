import '../../domain/models/border_color.dart';
import '../../domain/models/card_details.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import 'yugioh_deck_parser.dart';
import 'yugioh_gateway.dart';

/// Sous cette largeur, une image imprimée à 59 mm est sous 258 ppp : la
/// carte est signalée basse définition (Yugipedia, FT-118 AC-10).
const int yugiohLowResWidth = 600;

/// Identité d'une carte à travers ses artworks (FT-118 AC-5) : son nom
/// anglais, en minuscules, espaces réduits.
String yugiohIdentity(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Une réponse de `cardinfo.php` (YGOPRODeck) → cartes. Une carte sans
/// image est omise ; une réponse illisible ou une erreur : aucune carte.
List<YugiohCard> ygoprodeckCards(Object? json) {
  final data = json is Map ? json['data'] : null;
  if (data is! List) return const [];
  final out = <YugiohCard>[];
  for (final c in data) {
    if (c is! Map) continue;
    final id = c['id'];
    final name = c['name'];
    if (id is! num || name is! String) continue;
    final english = c['name_en'];
    final images = c['card_images'];
    final artworks = <YugiohArtwork>[
      if (images is List)
        for (final i in images)
          if (i is Map)
            if ((i['id'], i['image_url'], i['image_url_small']) case (
              final num p,
              final String image,
              final String small,
            ))
              YugiohArtwork(
                passcode: '${p.toInt()}',
                image: Uri.parse(image),
                thumbnail: Uri.parse(small),
              ),
    ];
    if (artworks.isEmpty) continue;
    out.add(
      YugiohCard(
        passcode: '${id.toInt()}',
        name: english is String && english.isNotEmpty ? english : name,
        type: c['type'] is String ? c['type'] as String : '',
        artworks: artworks,
        localName: english is String && english.isNotEmpty ? name : null,
      ),
    );
  }
  return out;
}

CardDetails _details(YugiohCard card) => CardDetails(faceNames: [card.name]);

/// L'artwork [artwork] de [card] → carte résolue. Le fond perdu est le
/// gris-bleu du cadre (`slate`) ; sur le web, l'échantillonneur du jeu le
/// relit sur l'image.
ResolvedCard yugiohResolvedCard(
  YugiohCard card,
  YugiohArtwork artwork, {
  required CardKey key,
  String set = YugiohDeckParser.set,
  String? number,
}) => ResolvedCard(
  key: key,
  name: card.name,
  faces: [CardFace(side: FaceSide.front, imageUrl: artwork.image)],
  identity: yugiohIdentity(card.name),
  thumbnailUrl: artwork.thumbnail,
  set: set,
  number: number ?? artwork.passcode,
  borderColor: BorderColor.slate,
  lowRes: _lowRes(artwork),
  details: _details(card),
);

/// L'artwork [artwork] de [card] → impression. Un artwork n'a ni extension
/// ni date : [Printing.undated].
Printing yugiohPrinting(
  YugiohCard card,
  YugiohArtwork artwork, {
  String set = YugiohDeckParser.set,
  String? number,
}) => Printing(
  set: set,
  setName: '',
  number: number ?? artwork.passcode,
  lang: 'en',
  name: card.name,
  printedName: null,
  artist: null,
  frameEffects: const [],
  releasedAt: Printing.undated,
  paper: true,
  digital: false,
  thumbnailUrl: artwork.thumbnail,
  layout: 'normal',
  lowRes: _lowRes(artwork),
  faces: [CardFace(side: FaceSide.front, imageUrl: artwork.image)],
  details: _details(card),
);

bool _lowRes(YugiohArtwork artwork) {
  final width = artwork.width;
  return width != null && width < yugiohLowResWidth;
}
