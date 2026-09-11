import 'package:flutter/foundation.dart';

/// EN-001 : iOS et Android montent la racine de composition mobile (pas
/// d'upscale, PDF seul, sortie dans Documents) ; tout le reste, la desktop.
bool isMobilePlatform(TargetPlatform platform) =>
    platform == TargetPlatform.iOS || platform == TargetPlatform.android;
