import '../game/game_id.dart';

import 'package:equatable/equatable.dart';

import 'card_language.dart';
import 'display_language.dart';
import 'print_settings.dart';

/// Facteur d'upscale. ×2 par défaut : les sources sont déjà à ~300 dpi, le
/// gain d'un ×4 porte sur le rendu perçu, pas la résolution utile (brief § 5).
enum Scale {
  x2(2),
  x3(3),
  x4(4);

  const Scale(this.factor);

  final int factor;

  String get label => '×$factor';
}

const Object _unset = Object();

/// Réglages du pipeline, tenus en mémoire pour la session (FT-002).
class ForgeSettings extends Equatable {
  const ForgeSettings({
    required this.outputDir,
    this.scale = Scale.x2,
    this.model,
    this.skipUpscale = false,
    this.print = const PrintSettings(),
    this.illustrationUpscale = 100,
    this.preferredLanguage = CardLanguage.en,
    this.game = GameId.magic,
    this.gameIntroSeen = false,
    this.displayLanguage,
  });

  /// Jeu choisi à l'accueil (FT-114), retenu d'un lancement à l'autre.
  final GameId game;

  /// La bulle « Nouveau : Pokémon » a été fermée (FT-114).
  final bool gameIntroSeen;

  /// Langue d'affichage choisie dans les Réglages (FT-130) ; `null` : celle
  /// du système ou du navigateur.
  final DisplayLanguage? displayLanguage;

  /// Langue des cartes sans suffixe `[xx]` (FT-079).
  final CardLanguage preferredLanguage;

  final String outputDir;
  final Scale scale;

  /// Nom du modèle du moteur (`.param`), `null` tant qu'aucun n'est connu.
  final String? model;

  /// L'utilisateur a accepté de continuer sans upscale.
  final bool skipUpscale;

  /// Réglages d'impression du PDF (FT-010).
  final PrintSettings print;

  /// Upscale de l'illustration (FT-063), 0 → 100 % par pas de 10 : le texte
  /// et le cadre sont toujours upscalés ; l'illustration des cadres reconnus
  /// mêle l'originale et l'upscalée. 100 : toute la carte, comme avant.
  final int illustrationUpscale;

  static const int illustrationStep = 10;

  ForgeSettings copyWith({
    String? outputDir,
    Scale? scale,
    Object? model = _unset,
    bool? skipUpscale,
    PrintSettings? print,
    int? illustrationUpscale,
    CardLanguage? preferredLanguage,
    GameId? game,
    bool? gameIntroSeen,
    DisplayLanguage? displayLanguage,
  }) {
    return ForgeSettings(
      outputDir: outputDir ?? this.outputDir,
      scale: scale ?? this.scale,
      model: model == _unset ? this.model : model as String?,
      skipUpscale: skipUpscale ?? this.skipUpscale,
      print: print ?? this.print,
      illustrationUpscale: illustrationUpscale ?? this.illustrationUpscale,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      game: game ?? this.game,
      gameIntroSeen: gameIntroSeen ?? this.gameIntroSeen,
      displayLanguage: displayLanguage ?? this.displayLanguage,
    );
  }

  @override
  List<Object?> get props => [
    outputDir,
    scale,
    model,
    skipUpscale,
    print,
    illustrationUpscale,
    preferredLanguage,
    game,
    gameIntroSeen,
    displayLanguage,
  ];
}
