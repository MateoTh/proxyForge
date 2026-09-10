import 'package:flutter/foundation.dart';

/// Charge le texte d'un asset (typiquement `rootBundle.loadString`).
typedef AssetLoader = Future<String> Function(String assetPath);

/// Licences des composants tiers **embarqués** dans le bundle (FT-036) :
/// upscayl-bin (AGPL-3.0), modèles Real-ESRGAN (BSD-3) et le NOTICE proxyforge.
/// Enregistrées dans `LicenseRegistry` pour apparaître dans `showLicensePage`,
/// aux côtés des licences des paquets Flutter/Dart (déjà agrégées par Flutter).
///
/// Le chargeur d'asset est injecté pour rester testable hors runtime Flutter.
Stream<LicenseEntry> proxyforgeLicenses(AssetLoader load) async* {
  yield LicenseEntryWithLineBreaks([
    'upscayl-bin (AGPL-3.0)',
  ], await load('assets/licenses/upscayl-bin-AGPL-3.0.txt'));
  yield LicenseEntryWithLineBreaks([
    'Real-ESRGAN models (BSD-3-Clause)',
  ], await load('assets/licenses/Real-ESRGAN-models-BSD-3.txt'));
  yield LicenseEntryWithLineBreaks([
    'proxyforge',
  ], await load('assets/licenses/NOTICE.txt'));
}
