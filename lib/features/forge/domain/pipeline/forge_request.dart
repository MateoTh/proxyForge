import 'package:equatable/equatable.dart';

import '../game/game.dart';
import '../models/forge_settings.dart';
import '../models/engine_status.dart';
import '../sheet_texts.dart';
import '../../../../l10n/fr/sheet_texts_fr.dart';

class ForgeRequest extends Equatable {
  const ForgeRequest({
    required this.text,
    required this.settings,
    required this.baseName,
    this.engine = const EngineDetecting(),
    this.game,
    this.sheetTexts = const SheetTextsFr(),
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

  /// FT-130 (pivot Q1) : textes de la planche de proxies (« Verso », ligne
  /// de gabarit Silhouette), dans la langue de l'app ; français par défaut.
  final SheetTexts sheetTexts;

  @override
  List<Object?> get props => [
    text,
    settings,
    baseName,
    engine,
    game,
    sheetTexts,
  ];
}
