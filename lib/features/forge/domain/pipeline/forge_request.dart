import 'package:equatable/equatable.dart';

import '../game/game.dart';
import '../models/forge_settings.dart';
import '../models/engine_status.dart';

class ForgeRequest extends Equatable {
  const ForgeRequest({
    required this.text,
    required this.settings,
    required this.baseName,
    this.engine = const EngineDetecting(),
    this.game,
  });

  /// Jeu du run (FT-114, choisi à l'accueil) ; `null` : celui de
  /// l'orchestrateur.
  final Game? game;

  /// Texte brut de la decklist.
  final String text;
  final ForgeSettings settings;

  /// `<nom-du-.txt>` ou `decklist` pour une decklist collée.
  final String baseName;

  /// Moteur d'upscale tel que détecté au lancement (FT-032).
  final EngineStatus engine;

  @override
  List<Object?> get props => [text, settings, baseName, engine, game];
}
