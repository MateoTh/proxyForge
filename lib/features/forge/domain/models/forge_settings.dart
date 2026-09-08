import 'package:equatable/equatable.dart';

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
    this.upscaylOverride,
    this.skipUpscale = false,
    this.output = OutputKind.both,
    this.print = const PrintSettings(),
  });

  final String outputDir;
  final Scale scale;

  /// Nom du modèle Upscayl (`.param`), `null` tant qu'aucun n'est connu.
  final String? model;

  /// Suffixe du verso dans le ZIP — convention Proxxied non confirmée, donc
  /// paramétrable (brief § « Point non résolu »).
  final String backSuffix;

  /// Binaire choisi manuellement, sinon détection automatique.
  final String? upscaylOverride;

  /// L'utilisateur a accepté de continuer sans upscale.
  final bool skipUpscale;

  /// ZIP Proxxied, PDF imprimable, ou les deux (FT-010).
  final OutputKind output;

  /// Réglages d'impression du PDF (FT-010).
  final PrintSettings print;

  ForgeSettings copyWith({
    String? outputDir,
    Scale? scale,
    Object? model = _unset,
    String? backSuffix,
    Object? upscaylOverride = _unset,
    bool? skipUpscale,
    OutputKind? output,
    PrintSettings? print,
  }) {
    return ForgeSettings(
      outputDir: outputDir ?? this.outputDir,
      scale: scale ?? this.scale,
      model: model == _unset ? this.model : model as String?,
      backSuffix: backSuffix ?? this.backSuffix,
      upscaylOverride: upscaylOverride == _unset
          ? this.upscaylOverride
          : upscaylOverride as String?,
      skipUpscale: skipUpscale ?? this.skipUpscale,
      output: output ?? this.output,
      print: print ?? this.print,
    );
  }

  @override
  List<Object?> get props => [
    outputDir,
    scale,
    model,
    backSuffix,
    upscaylOverride,
    skipUpscale,
    output,
    print,
  ];
}
