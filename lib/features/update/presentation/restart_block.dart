import '../../forge/presentation/cubit/forge_state.dart';

/// Pourquoi « Redémarrer » est indisponible (FT-135, Q4) : une planche en
/// génération, ou l'Aperçu dont les choix ne sont enregistrés nulle part.
enum RestartBlock { none, forge, preview }

RestartBlock restartBlockFor(ForgePhase phase) => switch (phase) {
  ForgePhase.running => RestartBlock.forge,
  ForgePhase.preview => RestartBlock.preview,
  ForgePhase.idle || ForgePhase.done || ForgePhase.failed => RestartBlock.none,
};
