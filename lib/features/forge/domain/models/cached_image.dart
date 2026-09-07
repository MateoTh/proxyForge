import 'package:equatable/equatable.dart';

/// Image d'une face, disponible sur disque.
class CachedImage extends Equatable {
  const CachedImage({required this.path, required this.fromCache});

  final String path;

  /// Vrai si aucun téléchargement n'a été nécessaire.
  final bool fromCache;

  @override
  List<Object?> get props => [path, fromCache];
}
