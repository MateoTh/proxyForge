import 'package:equatable/equatable.dart';

import 'border_color.dart';
import 'card_face.dart';
import 'deck_entry.dart';
import 'illustration_box.dart';

/// Carte d'exemple de l'onglet Rendu (FT-060) : la première carte non extra
/// de la decklist, pour les vignettes Avant / Après et la planche couleur.
class RenderSample extends Equatable {
  const RenderSample({
    required this.key,
    required this.name,
    required this.code,
    required this.front,
    required this.borderColor,
    this.thumbnailUrl,
    this.illustration,
  });

  final CardKey key;
  final String name;

  /// `OTJ 211`.
  final String code;

  /// Face avant imprimable (image Scryfall pleine définition).
  final CardFace front;
  final BorderColor borderColor;

  /// Vignette Scryfall `normal`, pour l'écran.
  final Uri? thumbnailUrl;

  /// Zone de l'illustration (FT-063), `null` si le cadre n'est pas reconnu.
  final IllustrationBox? illustration;

  /// `Kambal, Profiteering Mayor · OTJ 211` (en-tête de la planche).
  String get title => code.isEmpty ? name : '$name · $code';

  @override
  List<Object?> get props => [
    key,
    name,
    code,
    front,
    borderColor,
    thumbnailUrl,
    illustration,
  ];
}
