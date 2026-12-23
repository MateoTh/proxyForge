import 'package:equatable/equatable.dart';

/// Un art du catalogue MPC Autofill porté par une carte (FT-138) : le fichier
/// Google Drive et son créateur. C'est tout ce que la decklist en garde : la
/// vignette et l'image s'en déduisent, sans rappeler le catalogue.
class MpcArt extends Equatable {
  const MpcArt({required this.id, required this.creator});

  /// [creator] tel que le catalogue le donne : les crochets, qui fermeraient
  /// le suffixe de la decklist, deviennent des parenthèses.
  factory MpcArt.of({required String id, required String creator}) => MpcArt(
    id: id,
    creator: creator
        .replaceAll('[', '(')
        .replaceAll(']', ')')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim(),
  );

  /// L'hôte des vignettes et des images pleines.
  static const String host = 'drive.google.com';

  /// L'identifiant sert d'adresse et de nom de fichier alors qu'il peut venir
  /// d'une decklist importée : rien d'autre que ces caractères.
  static final RegExp idPattern = RegExp(r'^[A-Za-z0-9_-]+$');

  final String id;
  final String creator;

  /// « MPC · Dom ».
  String get legend => creator.isEmpty ? 'MPC' : 'MPC · $creator';

  /// L'image en pleine définition, demandée à la forge seulement.
  Uri get imageUrl => Uri.parse('https://$host/uc?id=$id&export=download');

  /// Vignette de 400 px : panneau et éventail.
  Uri get thumbnailUrl =>
      Uri.parse('https://$host/thumbnail?sz=w400-h400&id=$id');

  /// Vignette de 800 px : vue grande carte.
  Uri get largeUrl => Uri.parse('https://$host/thumbnail?sz=w800-h800&id=$id');

  @override
  List<Object?> get props => [id, creator];
}
