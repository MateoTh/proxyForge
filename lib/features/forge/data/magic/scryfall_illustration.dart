import '../../domain/models/illustration_box.dart';

/// Zone d'illustration d'une carte Magic (FT-063), d'après son objet
/// Scryfall : une table par `frame`, et les cas où l'illustration sort de la
/// boîte du cadre (EN-006 : sorti du modèle, propre à Magic).
abstract final class ScryfallIllustration {
  /// `frame` Scryfall mesurés le 2026-09-28 (spec FT-063 § Contexte).
  static const Map<String, IllustrationBox> _table = {
    '2015': IllustrationBox(
      frame: '2015',
      x: 0.0767,
      y: 0.1129,
      width: 0.8476,
      height: 0.4429,
    ),
    '2003': IllustrationBox(
      frame: '2003',
      x: 0.088,
      y: 0.115,
      width: 0.826,
      height: 0.441,
    ),
    '1993': IllustrationBox(
      frame: '1993',
      x: 0.127,
      y: 0.100,
      width: 0.758,
      height: 0.441,
    ),
  };

  static const Set<String> _layouts = {'normal', 'transform', 'modal_dfc'};

  /// Effets qui sortent l'illustration de la boîte du cadre.
  static const Set<String> _outsideEffects = {
    'extendedart',
    'showcase',
    'inverted',
    'etched',
    'fullart',
  };

  /// Boîte d'un objet carte Scryfall, ou `null` si son cadre n'est pas
  /// reconnu : il sera alors upscalé en entier.
  static IllustrationBox? detect(Map<String, Object?> card) {
    final box = _table[card['frame']];
    if (box == null) return null;
    if (!_layouts.contains(card['layout'])) return null;
    if (card['full_art'] == true) return null;
    if (card['border_color'] == 'borderless') return null;
    final effects = card['frame_effects'];
    if (effects is List && effects.any(_outsideEffects.contains)) return null;
    final types = [
      card['type_line'],
      if (card['card_faces'] case final List faces)
        for (final f in faces)
          if (f is Map) f['type_line'],
    ];
    for (final t in types) {
      if (t is String && (t.contains('Planeswalker') || t.contains('Battle'))) {
        return null;
      }
    }
    return box;
  }
}
