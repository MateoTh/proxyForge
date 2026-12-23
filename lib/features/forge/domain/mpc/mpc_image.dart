import 'package:equatable/equatable.dart';

import 'mpc_art.dart';

/// Un résultat du catalogue MPC Autofill (FT-138).
class MpcImage extends Equatable {
  const MpcImage({
    required this.id,
    required this.name,
    required this.creator,
    required this.dpi,
    this.tags = const [],
  });

  /// L'étiquette du catalogue pour un art modifié. Beaucoup d'images n'ont
  /// aucune étiquette : son absence ne prouve rien.
  static const String customArtTag = 'Custom Art';

  /// Identifiant du fichier Google Drive.
  final String id;

  /// Nom libre donné par le créateur (« Sol Ring (Dom) »).
  final String name;
  final String creator;
  final int dpi;
  final List<String> tags;

  bool get isCustomArt => tags.contains(customArtTag);

  MpcArt get art => MpcArt.of(id: id, creator: creator);

  @override
  List<Object?> get props => [id, name, creator, dpi, tags];
}
