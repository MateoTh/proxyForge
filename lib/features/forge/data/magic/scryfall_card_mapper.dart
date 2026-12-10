import 'face_extractor.dart';
import 'scryfall_illustration.dart';
import '../../domain/models/border_color.dart';
import '../../domain/models/card_details.dart';
import '../../domain/models/card_identifier.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/related_part.dart';
import '../../domain/models/resolved_card.dart';

/// Objet carte Scryfall (JSON décodé) → modèles du domaine. Partagé par la
/// résolution des cartes (FT-003) et celle des jetons (FT-020).
abstract final class ScryfallCardMapper {
  /// `border_color` Scryfall → couleur du fond perdu (FT-010 AC-6) :
  /// `borderless`, absent ou inconnu → noir.
  static BorderColor borderColorOf(String? value) => switch (value) {
    'white' => BorderColor.white,
    'silver' => BorderColor.silver,
    'gold' => BorderColor.gold,
    _ => BorderColor.black,
  };

  /// Layouts de jeton, même hors d'une extension de jetons (`Human // Wolf`
  /// est un `double_faced_token` promo).
  static const Set<String> _extraLayouts = {
    'token',
    'double_faced_token',
    'emblem',
  };

  /// `set_type: token` ou layout de jeton → nature lue sur `type_line` ;
  /// sinon une carte. Un donjon est `layout: normal` : c'est l'extension qui
  /// le trahit.
  static CardKind kindOf(Map<String, Object?> card) {
    final extra =
        card['set_type'] == 'token' || _extraLayouts.contains(card['layout']);
    if (!extra) return CardKind.card;
    final type = (card['type_line'] as String? ?? '').trim();
    if (type.startsWith('Emblem')) return CardKind.emblem;
    if (type.startsWith('Dungeon')) return CardKind.dungeon;
    if (type.startsWith('Card')) return CardKind.helper;
    return CardKind.token;
  }

  /// `all_parts` → parties liées ; un élément sans `id` ou sans `name` est
  /// ignoré.
  static List<RelatedPart> partsOf(Map<String, Object?> card) {
    final raw = card['all_parts'];
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map && e['id'] is String && e['name'] is String)
          RelatedPart(
            id: e['id'] as String,
            name: e['name'] as String,
            typeLine: e['type_line'] as String? ?? '',
            component: e['component'] as String? ?? '',
          ),
    ];
  }

  /// `image_uris.normal`, ou celle de la première face (DFC).
  static Uri? thumbnailOf(Map<String, Object?> card) {
    Uri? from(Object? uris) {
      if (uris is! Map) return null;
      final normal = uris['normal'];
      return normal is String ? Uri.parse(normal) : null;
    }

    final root = from(card['image_uris']);
    if (root != null) return root;
    final faces = card['card_faces'];
    if (faces is List && faces.isNotEmpty && faces.first is Map) {
      return from((faces.first as Map)['image_uris']);
    }
    return null;
  }

  /// `normal` de la 2ᵉ face (FT-064), seulement quand chaque face a sa
  /// propre image (transform, MDFC, jeton recto-verso) : une image à la
  /// racine (flip, split, adventure) n'a pas de verso distinct.
  static Uri? backThumbnailOf(Map<String, Object?> card) {
    if (card['image_uris'] is Map) return null;
    final faces = card['card_faces'];
    if (faces is! List || faces.length < 2 || faces[1] is! Map) return null;
    final uris = (faces[1] as Map)['image_uris'];
    final normal = uris is Map ? uris['normal'] : null;
    return normal is String ? Uri.parse(normal) : null;
  }

  /// Détails de la vue grande carte (FT-084). Une carte à une image garde
  /// son nom entier (« Fire // Ice ») ; une double face a un nom et un
  /// artiste par face.
  static CardDetails detailsOf(Map<String, Object?> card) {
    final name = card['name'] as String? ?? '';
    final faces = card['card_faces'];
    final perFace = FaceExtractor.isTwoSided(card) && faces is List
        ? [
            for (final f in faces)
              if (f is Map) f,
          ]
        : const <Map<Object?, Object?>>[];
    final released = card['released_at'];
    final effects = card['frame_effects'];
    return CardDetails(
      faceNames: perFace.isEmpty
          ? [if (name.isNotEmpty) name]
          : [for (final f in perFace) f['name'] as String? ?? name],
      faceArtists: [for (final f in perFace) f['artist'] as String?],
      artist: card['artist'] as String?,
      setName: card['set_name'] as String?,
      releaseYear: released is String
          ? DateTime.tryParse(released)?.year
          : null,
      frameEffects: [
        if (effects is List)
          for (final e in effects)
            if (e is String) e,
      ],
      promo: card['promo'] == true,
      borderColor: card['border_color'] as String?,
    );
  }

  /// Carte résolue sous [key], ou `null` sans aucune face imprimable.
  /// [fallbackName] : nom écrit par l'utilisateur si Scryfall n'en donne pas.
  static ResolvedCard? toResolved(
    Map<String, Object?> card, {
    required CardKey key,
    required FaceExtractor faces,
    String? fallbackName,
  }) {
    final cardFaces = faces.extract(card);
    if (cardFaces.isEmpty) return null;
    return ResolvedCard(
      key: key,
      name: card['name'] as String? ?? fallbackName ?? '',
      faces: cardFaces,
      identity: card['oracle_id'] as String?,
      thumbnailUrl: thumbnailOf(card),
      backThumbnailUrl: backThumbnailOf(card),
      set: card['set'] as String?,
      number: card['collector_number'] as String?,
      borderColor: borderColorOf(card['border_color'] as String?),
      kind: kindOf(card),
      parts: partsOf(card),
      illustration: ScryfallIllustration.detect(card),
      lang: card['lang'] as String? ?? 'en',
      printedName: card['printed_name'] as String?,
      lowRes: card['image_status'] == 'lowres',
      details: detailsOf(card),
    );
  }

  /// La carte répond-elle à l'identifiant ? Par `id` exact, par set + numéro,
  /// ou par nom (de carte ou de face), sans casse ni espaces de bord.
  static bool matches(CardIdentifier id, Map<String, Object?> card) {
    switch (id) {
      case IdIdentifier(id: final wanted):
        return card['id'] == wanted;
      case SetNumberIdentifier(:final set, :final number):
        return _eq(card['set'], set) && _eq(card['collector_number'], number);
      case NameIdentifier(:final name):
        if (_eq(card['name'], name)) return true;
        final faces = card['card_faces'];
        return faces is List &&
            faces.any((f) => f is Map && _eq(f['name'], name));
    }
  }

  static bool _eq(Object? a, String b) => a is String && _norm(a) == _norm(b);

  /// Sans casse ni espaces de bord, `//` entouré d'un espace : `Fire//Ice`
  /// est `Fire // Ice`.
  static String _norm(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s*//\s*'), ' // ');
}
