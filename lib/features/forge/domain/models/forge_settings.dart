import 'package:equatable/equatable.dart';

import 'card_language.dart';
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
    this.backSuffix = ' (back)',
    this.skipUpscale = false,
    this.output = OutputKind.pdf,
    this.print = const PrintSettings(),
    this.illustrationUpscale = 100,
    this.preferredLanguage = CardLanguage.en,
  });

  /// Langue des cartes sans suffixe `[xx]` (FT-079).
  final CardLanguage preferredLanguage;

  final String outputDir;
  final Scale scale;

  /// Nom du modèle du moteur (`.param`), `null` tant qu'aucun n'est connu.
  final String? model;

  /// Suffixe du verso dans le ZIP — convention de nommage attendue à l'import
  /// non confirmée, donc paramétrable (brief § « Point non résolu »).
  final String backSuffix;

  /// L'utilisateur a accepté de continuer sans upscale.
  final bool skipUpscale;

  /// ZIP d'images, PDF imprimable, ou les deux (FT-010). Par défaut le
  /// **PDF seul** (FT-053) : le ZIP ne sert qu'à un import ailleurs.
  final OutputKind output;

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
    String? backSuffix,
    bool? skipUpscale,
    OutputKind? output,
    PrintSettings? print,
    int? illustrationUpscale,
    CardLanguage? preferredLanguage,
  }) {
    return ForgeSettings(
      outputDir: outputDir ?? this.outputDir,
      scale: scale ?? this.scale,
      model: model == _unset ? this.model : model as String?,
      backSuffix: backSuffix ?? this.backSuffix,
      skipUpscale: skipUpscale ?? this.skipUpscale,
      output: output ?? this.output,
      print: print ?? this.print,
      illustrationUpscale: illustrationUpscale ?? this.illustrationUpscale,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    );
  }

  @override
  List<Object?> get props => [
    outputDir,
    scale,
    model,
    backSuffix,
    skipUpscale,
    output,
    print,
    illustrationUpscale,
    preferredLanguage,
  ];
}
