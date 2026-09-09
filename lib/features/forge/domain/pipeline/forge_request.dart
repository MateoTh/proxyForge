import 'package:equatable/equatable.dart';

import '../models/forge_settings.dart';
import '../models/engine_status.dart';

class ForgeRequest extends Equatable {
  const ForgeRequest({
    required this.text,
    required this.settings,
    required this.zipBaseName,
    this.engine = const EngineDetecting(),
  });

  /// Texte brut de la decklist.
  final String text;
  final ForgeSettings settings;

  /// `<nom-du-.txt>` ou `decklist` pour une decklist collée.
  final String zipBaseName;

  /// Moteur d'upscale tel que détecté au lancement (FT-032).
  final EngineStatus engine;

  @override
  List<Object?> get props => [text, settings, zipBaseName, engine];
}
