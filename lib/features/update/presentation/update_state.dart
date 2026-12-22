import 'package:equatable/equatable.dart';

import '../domain/app_version.dart';

/// État du bandeau de mise à jour (FT-115, FT-135 : E0 à E6 de la spec).
sealed class UpdateState extends Equatable {
  const UpdateState();
}

/// Pas de bandeau.
class UpdateIdle extends UpdateState {
  const UpdateIdle();

  @override
  List<Object?> get props => const [];
}

/// Version trouvée (E1) ; sans [automatic] (version portable, Release sans
/// installeur vérifiable) : bandeau FT-115 avec le lien (E0).
class UpdateAvailable extends UpdateState {
  const UpdateAvailable(this.version, {this.automatic = false});

  final AppVersion version;
  final bool automatic;

  @override
  List<Object?> get props => [version, automatic];
}

/// Téléchargement en cours (E2), [percent] de 0 à 100.
class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.version, this.percent);

  final AppVersion version;
  final int percent;

  @override
  List<Object?> get props => [version, percent];
}

/// Installeur téléchargé et vérifié, prêt à lancer (E3).
class UpdateReady extends UpdateState {
  const UpdateReady(this.version);

  final AppVersion version;

  @override
  List<Object?> get props => [version];
}

/// Échec (E4) ; [atLaunch] : constaté au lancement, l'app est encore dans
/// l'ancienne version (E5). Sans [canRetry], seul le lien manuel reste.
class UpdateFailed extends UpdateState {
  const UpdateFailed(
    this.version, {
    this.atLaunch = false,
    this.canRetry = true,
  });

  final AppVersion version;
  final bool atLaunch;
  final bool canRetry;

  @override
  List<Object?> get props => [version, atLaunch, canRetry];
}

/// Premier lancement de la nouvelle version (E6).
class UpdateDone extends UpdateState {
  const UpdateDone(this.version);

  final AppVersion version;

  @override
  List<Object?> get props => [version];
}
