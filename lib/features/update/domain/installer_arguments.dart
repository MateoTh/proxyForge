/// Ligne de commande de l'installeur lancé par l'app (FT-135) : sans
/// fenêtre ni boîte de message, sans redémarrage du PC, ferme l'app si elle
/// tourne encore, la relance à la fin (`/RELAUNCH=1`, lu par
/// `proxyforge.iss`), journal dans [logPath].
List<String> silentInstallArguments({required String logPath}) => [
  '/VERYSILENT',
  '/SUPPRESSMSGBOXES',
  '/NORESTART',
  '/CLOSEAPPLICATIONS',
  '/RELAUNCH=1',
  '/LOG=$logPath',
];
