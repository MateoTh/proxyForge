import 'package:flutter/widgets.dart';

/// Clés du bandeau de mise à jour (FT-115).
abstract final class UpdateKeys {
  static const banner = Key('update.banner');
  static const notice = Key('update.notice');
  static const dismiss = Key('update.dismiss');
}

/// Copy figée (FT-115, contrat UI).
String updateAvailableLabel(String version) =>
    'proxyforge $version est disponible';
const String updateDownloadLabel = 'Télécharger';
const String updateDismissLabel = 'Ignorer cette version';
