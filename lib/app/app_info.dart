import 'package:package_info_plus/package_info_plus.dart';

/// Identité de l'application. Le nom, le copyright et l'URL source sont figés ;
/// la **version** est lue depuis le bundle (donc `pubspec.yaml`, source unique)
/// au démarrage via [loadAppInfo] (FT-041).
const String appName = 'proxyforge';
const String appCopyright = '© 2026 Thiebault Matéo';

/// URL publique du code source du moteur d'upscale (AGPL-3.0) — affichée dans
/// l'écran À-propos, source correspondante au sens de l'AGPL.
const String engineSourceUrl = 'github.com/upscayl/upscayl-ncnn';

/// Version / build affichés (écran À-propos, page de licences). Valeurs de
/// repli neutres tant que [loadAppInfo] n'a pas renseigné le bundle.
String appVersion = '—';
String appBuild = '—';

/// Renseigne [appVersion] / [appBuild] depuis le bundle (rempli à partir de
/// `pubspec.yaml` à la compilation). [probe] est injectable pour les tests ;
/// par défaut `PackageInfo.fromPlatform`.
Future<void> loadAppInfo([Future<PackageInfo> Function()? probe]) async {
  final info = await (probe ?? PackageInfo.fromPlatform)();
  appVersion = info.version;
  appBuild = info.buildNumber;
}
