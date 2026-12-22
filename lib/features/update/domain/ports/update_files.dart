import 'dart:io';

import '../app_version.dart';

/// Dossier des fichiers de mise à jour (FT-135), hors du dossier du
/// programme.
abstract interface class UpdateFiles {
  /// Où écrire l'installeur de [version] (dossier créé au besoin).
  Future<File> installerFor(AppVersion version);

  /// Journal de l'installation de [version].
  Future<String> logPathFor(AppVersion version);

  /// Efface tout le dossier ; ne lève jamais.
  Future<void> clear();
}
