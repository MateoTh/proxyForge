import 'package:equatable/equatable.dart';

import 'forge_settings.dart';

/// Un appel `upscayl-bin` : tout le dossier `raw/` vers `upscaled/`.
class UpscaleJob extends Equatable {
  const UpscaleJob({
    required this.binaryPath,
    required this.modelsDir,
    required this.model,
    required this.scale,
    required this.inputDir,
    required this.outputDir,
  });

  final String binaryPath;
  final String modelsDir;
  final String model;
  final Scale scale;
  final String inputDir;
  final String outputDir;

  /// Ordre du script : `-i -o -s -n -m -f png`.
  List<String> get arguments => [
    '-i',
    inputDir,
    '-o',
    outputDir,
    '-s',
    '${scale.factor}',
    '-n',
    model,
    '-m',
    modelsDir,
    '-f',
    'png',
  ];

  @override
  List<Object?> get props => [
    binaryPath,
    modelsDir,
    model,
    scale,
    inputDir,
    outputDir,
  ];
}

sealed class UpscaleOutcome extends Equatable {
  const UpscaleOutcome();
}

class UpscaleSucceeded extends UpscaleOutcome {
  const UpscaleSucceeded();

  @override
  List<Object?> get props => const [];
}

/// Code de retour ≠ 0, binaire introuvable, chemin trop long… `message` est
/// journalisé, pas affiché.
class UpscaleFailed extends UpscaleOutcome {
  const UpscaleFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Arrêté par `kill()` (annulation).
class UpscaleKilled extends UpscaleOutcome {
  const UpscaleKilled();

  @override
  List<Object?> get props => const [];
}

/// Progression d'`upscayl-bin` (FT-014) : images terminées et avancement
/// (0..1) de l'image en cours, lus sur stderr.
class UpscaleTick extends Equatable {
  const UpscaleTick({required this.done, required this.fraction});

  final int done;
  final double fraction;

  @override
  List<Object?> get props => [done, fraction];
}
