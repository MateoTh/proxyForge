/// Démarre l'installeur sans l'attendre (FT-135, AC-5). Lève si le
/// démarrage échoue.
abstract interface class InstallerLauncher {
  Future<void> launch(String executable, List<String> arguments);
}
