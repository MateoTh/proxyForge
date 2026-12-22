import 'package:flutter/foundation.dart';

/// Charge le texte d'un asset (typiquement `rootBundle.loadString`).
typedef AssetLoader = Future<String> Function(String assetPath);

/// Licences des composants tiers **embarqués** dans le bundle (FT-036) :
/// upscayl-bin (AGPL-3.0), modèles Real-ESRGAN (BSD-3), le NOTICE proxyforge
/// les polices OFL (FT-091) et le gabarit de coupe de Silhouette Card Maker
/// (MIT, FT-137).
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
  // FT-137 : gabarit de coupe de Silhouette Card Maker.
  yield LicenseEntryWithLineBreaks([
    'Silhouette Card Maker (MIT)',
  ], await load('assets/licenses/silhouette-card-maker-MIT.txt'));
  yield LicenseEntryWithLineBreaks([
    'proxyforge',
  ], await load('assets/licenses/NOTICE.txt'));
  // FT-091 : polices embarquées (SIL Open Font License 1.1).
  for (final (name, file) in [
    ('Archivo', 'OFL-Archivo.txt'),
    ('Martian Mono', 'OFL-MartianMono.txt'),
    ('Big Shoulders Display', 'OFL-BigShoulders.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([
      '$name (OFL-1.1)',
    ], await load('assets/fonts/$file'));
  }
}
