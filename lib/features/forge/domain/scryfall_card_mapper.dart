import 'face_extractor.dart';
import 'models/border_color.dart';
import 'models/card_identifier.dart';
import 'models/deck_entry.dart';
import 'models/related_part.dart';
import 'models/resolved_card.dart';

/// Objet carte Scryfall (JSON décodé) → modèles du domaine. Partagé par la
/// résolution des cartes (FT-003) et celle des jetons (FT-020).
abstract final class ScryfallCardMapper {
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
      oracleId: card['oracle_id'] as String?,
      thumbnailUrl: thumbnailOf(card),
      set: card['set'] as String?,
      number: card['collector_number'] as String?,
      borderColor: BorderColor.fromScryfall(card['border_color'] as String?),
      kind: kindOf(card),
      parts: partsOf(card),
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

  static bool _eq(Object? a, String b) =>
      a is String && a.trim().toLowerCase() == b.trim().toLowerCase();
}
