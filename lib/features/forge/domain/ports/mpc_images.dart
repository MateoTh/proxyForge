import '../models/cached_image.dart';
import '../mpc/mpc_art.dart';

/// Port : les images MPC en pleine définition, coupées au format de la carte
/// (FT-138). Demandées à la forge seulement, une à la fois.
abstract interface class MpcImages {
  /// Lève un `SourceError` : refus de Google ou panne. Aucune relance.
  Future<CachedImage> fetch(MpcArt art);

  /// La forge est annulée : le téléchargement en cours est coupé, ceux qui
  /// attendent sont abandonnés.
  void abort();

  /// Google refuse les vignettes jusqu'au prochain lancement : « Réessayer »
  /// n'a plus de sens.
  bool get thumbnailsRefused;

  /// « Réessayer » sous une vignette : son échec est oublié.
  void retryThumbnail(Uri url);
}
