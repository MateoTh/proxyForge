import 'package:flutter/foundation.dart';

/// Racine de composition montée par `main` (EN-001, EN-005).
enum AppRoot { desktop, mobile, web }

/// EN-001 : iOS et Android montent la racine de composition mobile (pas
/// d'upscale, PDF seul, sortie dans Documents) ; tout le reste, la desktop.
bool isMobilePlatform(TargetPlatform platform) =>
    platform == TargetPlatform.iOS || platform == TargetPlatform.android;

/// EN-005 : le web prime sur la plateforme — dans un navigateur,
/// `defaultTargetPlatform` vaut l'OS du visiteur (un navigateur Android
/// monterait sinon la racine mobile, qui plante sans disque).
AppRoot appRootFor({required bool isWeb, required TargetPlatform platform}) {
  if (isWeb) return AppRoot.web;
  if (isMobilePlatform(platform)) return AppRoot.mobile;
  return AppRoot.desktop;
}
