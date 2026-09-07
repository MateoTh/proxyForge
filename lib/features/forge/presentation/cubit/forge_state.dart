import 'package:equatable/equatable.dart';

import '../../domain/models/cache_stats.dart';
import '../../domain/models/decklist_parse_result.dart';
import '../../domain/models/forge_failure.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/upscayl_status.dart';
import '../../domain/pipeline/forge_event.dart';

enum ForgePhase { idle, running, done, failed }

/// Decklist chargée : rien, un fichier, ou du texte collé.
sealed class DecklistInput extends Equatable {
  const DecklistInput();

  String? get text;

  /// `<nom sans .txt>` ou `decklist`.
  String get zipBaseName;
}

class NoDecklist extends DecklistInput {
  const NoDecklist();

  @override
  String? get text => null;

  @override
  String get zipBaseName => 'decklist';

  @override
  List<Object?> get props => const [];
}

class FileDecklist extends DecklistInput {
  const FileDecklist({required this.name, required this.text});

  final String name;

  @override
  final String text;

  @override
  String get zipBaseName => name.toLowerCase().endsWith('.txt')
      ? name.substring(0, name.length - 4)
      : name;

  @override
  List<Object?> get props => [name, text];
}

class PastedDecklist extends DecklistInput {
  const PastedDecklist(this.text);

  @override
  final String text;

  @override
  String get zipBaseName => 'decklist';

  @override
  List<Object?> get props => [text];
}

enum ForgeStep { parse, resolve, download, upscale, zip }

enum StepStatus { todo, active, done, skipped }

class StepProgress extends Equatable {
  const StepProgress({
    required this.step,
    required this.status,
    this.detail = '',
    this.fraction,
  });

  final ForgeStep step;
  final StepStatus status;

  /// Sous-texte mono à droite du titre.
  final String detail;

  /// `null` = indéterminé.
  final double? fraction;

  int get number => step.index + 1;

  @override
  List<Object?> get props => [step, status, detail, fraction];
}

class RunSummary extends Equatable {
  const RunSummary({required this.lineCount, required this.cardCount});

  final int lineCount;
  final int cardCount;

  @override
  List<Object?> get props => [lineCount, cardCount];
}

class ForgeOutcome extends Equatable {
  const ForgeOutcome({
    required this.zipPath,
    required this.fileCount,
    required this.bytes,
  });

  final String zipPath;
  final int fileCount;
  final int bytes;

  String get zipName => zipPath.split(RegExp(r'[\\/]')).last;

  @override
  List<Object?> get props => [zipPath, fileCount, bytes];
}

class ForgeWarnings extends Equatable {
  const ForgeWarnings({
    this.unrecognized = const [],
    this.notFound = const [],
    this.upscaleSkipped,
  });

  final List<UnrecognizedLine> unrecognized;
  final List<NotFoundCard> notFound;

  /// `null` si l'upscale a eu lieu ; sinon la raison, qui choisit la copy.
  final UpscaleSkipReason? upscaleSkipped;

  int get count =>
      unrecognized.length + notFound.length + (upscaleSkipped != null ? 1 : 0);

  bool get isEmpty => count == 0;

  ForgeWarnings copyWith({
    List<UnrecognizedLine>? unrecognized,
    List<NotFoundCard>? notFound,
    UpscaleSkipReason? upscaleSkipped,
  }) => ForgeWarnings(
    unrecognized: unrecognized ?? this.unrecognized,
    notFound: notFound ?? this.notFound,
    upscaleSkipped: upscaleSkipped ?? this.upscaleSkipped,
  );

  @override
  List<Object?> get props => [unrecognized, notFound, upscaleSkipped];
}

const Object _unset = Object();

class ForgeState extends Equatable {
  const ForgeState({
    required this.settings,
    this.phase = ForgePhase.idle,
    this.input = const NoDecklist(),
    this.upscayl = const UpscaylUnknown(),
    this.cache,
    this.settingsOpen = false,
    this.summary,
    this.steps = const [],
    this.outcome,
    this.warnings = const ForgeWarnings(),
    this.failure,
  });

  final ForgePhase phase;
  final DecklistInput input;
  final ForgeSettings settings;
  final UpscaylStatus upscayl;
  final CacheStats? cache;
  final bool settingsOpen;
  final RunSummary? summary;
  final List<StepProgress> steps;
  final ForgeOutcome? outcome;
  final ForgeWarnings warnings;
  final ForgeFailure? failure;

  bool get hasDecklist => (input.text ?? '').trim().isNotEmpty;

  /// « Forger » : decklist non vide, pas de run en cours, et Upscayl détecté
  /// ou « Continuer sans upscale » accepté.
  bool get canForge =>
      hasDecklist &&
      phase != ForgePhase.running &&
      (upscayl is UpscaylDetected || settings.skipUpscale);

  ForgeState copyWith({
    ForgePhase? phase,
    DecklistInput? input,
    ForgeSettings? settings,
    UpscaylStatus? upscayl,
    Object? cache = _unset,
    bool? settingsOpen,
    Object? summary = _unset,
    List<StepProgress>? steps,
    Object? outcome = _unset,
    ForgeWarnings? warnings,
    Object? failure = _unset,
  }) {
    return ForgeState(
      phase: phase ?? this.phase,
      input: input ?? this.input,
      settings: settings ?? this.settings,
      upscayl: upscayl ?? this.upscayl,
      cache: cache == _unset ? this.cache : cache as CacheStats?,
      settingsOpen: settingsOpen ?? this.settingsOpen,
      summary: summary == _unset ? this.summary : summary as RunSummary?,
      steps: steps ?? this.steps,
      outcome: outcome == _unset ? this.outcome : outcome as ForgeOutcome?,
      warnings: warnings ?? this.warnings,
      failure: failure == _unset ? this.failure : failure as ForgeFailure?,
    );
  }

  @override
  List<Object?> get props => [
    phase,
    input,
    settings,
    upscayl,
    cache,
    settingsOpen,
    summary,
    steps,
    outcome,
    warnings,
    failure,
  ];
}
