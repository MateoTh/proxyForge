// FT-130 : le français de l'app, déplacé tel quel depuis
// features/update/presentation/update_keys.dart (I1).

/// Copy figée (FT-115, contrat UI).
String updateAvailableLabel(String version) =>
    'proxyforge $version est disponible';
const String updateDownloadLabel = 'Télécharger';
const String updateDismissLabel = 'Ignorer cette version';

/// Copy figée (FT-135, contrat UI).
const String updateInstallLabel = 'Mettre à jour';
String updateDownloadingLabel(String version, String percent) =>
    'Téléchargement de proxyforge $version… $percent';
const String updateCancelLabel = 'Annuler';
String updateReadyLabel(String version) => 'proxyforge $version est prêt';
const String updateRestartLabel = 'Redémarrer';
const String updateBlockedByForgeLabel =
    'Redémarrage possible à la fin de la forge';
const String updateBlockedByPreviewLabel =
    'Exporte ou termine ton deck pour redémarrer';
const String updateFailedLabel = 'La mise à jour n’a pas abouti';
String updateFailedAtLaunchLabel(String version) =>
    'La mise à jour vers $version n’a pas abouti';
const String updateRetryLabel = 'Réessayer';
const String updateManualLabel = 'Télécharger l’installeur';
String updateDoneLabel(String version) => 'proxyforge est à jour ($version)';
const String updateHideLabel = 'Masquer';
