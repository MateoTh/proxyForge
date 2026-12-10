import 'package:equatable/equatable.dart';

/// Zone de l'illustration d'une carte (FT-063), relative à son image (0–1) :
/// là, l'upscale est dosé par le curseur ; ailleurs (texte, cadre, symboles),
/// l'image est toujours upscalée.
class IllustrationBox extends Equatable {
  const IllustrationBox({
    required this.frame,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  /// Version de la table des cadres (Magic : `ScryfallIllustration`) :
  /// elle entre dans la clé du cache des mélanges.
  static const String tableVersion = 'v1';

  /// Cadre reconnu (Magic : `frame` Scryfall).
  final String frame;
  final double x;
  final double y;
  final double width;
  final double height;

  @override
  List<Object?> get props => [frame, x, y, width, height];
}
