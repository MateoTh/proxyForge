import 'package:flutter/widgets.dart';

import 'presentation/update_cubit.dart';

/// Lien de l'installeur Windows (même valeur que `windowsDownloadUrl`,
/// FT-110).
const String updateDownloadUrl =
    'https://github.com/MateoTh/proxyForge/releases/latest/download/'
    'proxyforge-windows-setup.exe';

/// Option d'essai (FT-115) : la recherche tourne aussi sur un desktop non
/// Windows. Jamais passée par le workflow de publication.
const bool forceUpdateCheck = bool.fromEnvironment(
  'PROXYFORGE_FORCE_UPDATE_CHECK',
);

/// Recherche active : Windows desktop, ou desktop avec [force].
bool updateCheckEnabled({
  required bool isWeb,
  required TargetPlatform platform,
  bool force = forceUpdateCheck,
}) => throw UnimplementedError();

/// Page desktop avec son bandeau de mise à jour ; [child] seul quand la
/// recherche est inactive. [create] remplace le câblage réel (tests).
Widget updateHome({
  required Widget child,
  bool? enabled,
  UpdateCubit Function()? create,
}) => throw UnimplementedError();
