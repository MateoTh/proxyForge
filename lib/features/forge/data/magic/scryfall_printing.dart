import '../../domain/models/printing.dart';
import 'face_extractor.dart';
import 'scryfall_card_mapper.dart';
import 'scryfall_illustration.dart';

/// Une impression Magic d'après son objet Scryfall (FT-008 ; EN-006 : sorti
/// du modèle).
abstract final class ScryfallPrinting {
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
      fullArt: json['full_art'] == true,
      promo: json['promo'] == true,
      lowRes: json['image_status'] == 'lowres',
      illustration: ScryfallIllustration.detect(json),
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
}
