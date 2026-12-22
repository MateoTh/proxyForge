import 'package:equatable/equatable.dart';

import '../../../domain/models/pdf_document.dart';
import '../../../domain/models/print_plan.dart';
import '../../../domain/models/decklist_parse_result.dart';
import '../../../domain/pipeline/forge_event.dart';

/// Sentinelle des `copyWith` : « paramètre non fourni », distinct de `null`.
const Object _unset = Object();

enum ForgeStep { parse, resolve, download, upscale, pdf }

enum StepStatus { todo, active, done, skipped }

/// Une image du run (FT-096) : une face de carte, dans l'ordre du
/// téléchargement.
class RunImage extends Equatable {
  const RunImage({required this.name, this.path, this.ready = false});

  /// Nom de la carte.
  final String name;

  /// Chemin de l'image téléchargée ; `null` tant qu'elle ne l'est pas.
  final String? path;

  /// Upscalée (cache ou moteur), ou upscale sauté : l'image est celle qui
  /// sera imprimée.
  final bool ready;

  RunImage copyWith({String? path, bool? ready}) =>
      RunImage(name: name, path: path ?? this.path, ready: ready ?? this.ready);

  @override
  List<Object?> get props => [name, path, ready];
}

/// L'avancement d'un run, pour l'écran En cours (FT-096) : le compteur de
/// l'étape active, sa barre, et les images de la grille.
class RunProgress extends Equatable {
  const RunProgress({
    this.images = const [],
    this.done,
    this.total,
    this.fraction,
    this.found,
    this.cacheHits = 0,
    this.imageCount = 0,
    this.blendPercent,
  });

  final List<RunImage> images;

  /// Compteur de l'étape active, en images ; `null` : pas de compteur.
  final int? done;
  final int? total;

  /// Barre du compteur, 0..1 ; `null` : indéterminée.
  final double? fraction;

  /// Cartes résolues ; `null` avant la fin de la résolution.
  final int? found;

  /// Images reprises du cache pendant le téléchargement.
  final int cacheHits;

  /// Images à télécharger.
  final int imageCount;

  /// Part d'upscale de l'illustration (FT-069) ; `null` hors mélange.
  final int? blendPercent;

  RunProgress copyWith({
    List<RunImage>? images,
    Object? done = _unset,
    Object? total = _unset,
    Object? fraction = _unset,
    int? found,
    int? cacheHits,
    int? imageCount,
    int? blendPercent,
  }) => RunProgress(
    images: images ?? this.images,
    done: done == _unset ? this.done : done as int?,
    total: total == _unset ? this.total : total as int?,
    fraction: fraction == _unset ? this.fraction : fraction as double?,
    found: found ?? this.found,
    cacheHits: cacheHits ?? this.cacheHits,
    imageCount: imageCount ?? this.imageCount,
    blendPercent: blendPercent ?? this.blendPercent,
  );

  @override
  List<Object?> get props => [
    images,
    done,
    total,
    fraction,
    found,
    cacheHits,
    imageCount,
    blendPercent,
  ];
}

/// FT-109 : temps restant de l'étape Upscale (desktop). [remaining] `null` :
/// l'estimation n'est pas encore fiable (« Estimation… »).
class StepEta extends Equatable {
  const StepEta([this.remaining]);

  final Duration? remaining;

  @override
  List<Object?> get props => [remaining];
}

class StepProgress extends Equatable {
  const StepProgress({
    required this.step,
    required this.status,
    this.detail = '',
    this.fraction,
    this.eta,
  });

  final ForgeStep step;
  final StepStatus status;

  /// Sous-texte mono à droite du titre.
  final String detail;

  /// `null` = indéterminé.
  final double? fraction;

  /// FT-109 : temps restant (étape Upscale en cours) ; `null` : rien.
  final StepEta? eta;

  int get number => step.index + 1;

  StepProgress copyWith({
    StepStatus? status,
    String? detail,
    Object? fraction = _unset,
    Object? eta = _unset,
  }) => StepProgress(
    step: step,
    status: status ?? this.status,
    detail: detail ?? this.detail,
    fraction: fraction == _unset ? this.fraction : fraction as double?,
    eta: eta == _unset ? this.eta : eta as StepEta?,
  );

  @override
  List<Object?> get props => [step, status, detail, fraction, eta];
}

class RunSummary extends Equatable {
  const RunSummary({required this.lineCount, required this.cardCount});

  final int lineCount;
  final int cardCount;

  @override
  List<Object?> get props => [lineCount, cardCount];
}

/// Le PDF imprimable écrit (FT-011). `pageCount == 0` : aucun fichier.
class PdfOutcome extends Equatable {
  const PdfOutcome({
    required this.path,
    required this.pageCount,
    required this.bytes,
    required this.paper,
    required this.duplexPages,
    this.kind = PdfDocumentKind.single,
    this.plan,
  });

  final String path;
  final int pageCount;
  final int bytes;

  /// Libellé du papier (`A3`).
  final String paper;

  /// Pages `1..duplexPages` en recto-verso, les suivantes en simple face
  /// (FT-015). `0` : tout simple face ; `== pageCount` : tout recto-verso.
  final int duplexPages;

  /// Nature du fichier (FT-054) : `single`, ou l'une des deux moitiés d'un
  /// plan scindé — c'est elle qui nomme sa section à Terminé.
  final PdfDocumentKind kind;

  /// Plan d'impression du PDF écrit (FT-046) : les vignettes mobiles se
  /// rendent depuis lui. Hors égalité (charge utile, arrive avec le PDF).
  final PrintPlan? plan;

  String get name => path.split(RegExp(r'[\\/]')).last;

  /// Une feuille recto-verso porte deux pages.
  int get sheets => duplexPages ~/ 2 + (pageCount - duplexPages);

  @override
  List<Object?> get props => [path, pageCount, bytes, paper, duplexPages, kind];
}

/// Sortie du run : le ou les PDF (FT-011, seule sortie depuis FT-095).
class ForgeOutcome extends Equatable {
  const ForgeOutcome({this.pdfs = const []});

  /// Les PDF écrits (FT-054) : un seul, ou le recto-verso puis le recto.
  final List<PdfOutcome> pdfs;

  /// Premier PDF, quand un seul fichier a du sens (chemin à révéler, plan).
  PdfOutcome? get pdf => pdfs.isEmpty ? null : pdfs.first;

  /// Fichier à révéler : le premier PDF.
  String? get revealPath => pdf?.path;

  @override
  List<Object?> get props => [pdfs];
}

class ForgeWarnings extends Equatable {
  const ForgeWarnings({
    this.unrecognized = const [],
    this.notFound = const [],
    this.upscaleSkipped,
    this.sheetFill,
    this.mpcUnavailable = 0,
  });

  final List<UnrecognizedLine> unrecognized;
  final List<NotFoundCard> notFound;

  /// `null` si l'upscale a eu lieu ; sinon la raison, qui choisit la copy.
  final UpscaleSkipReason? upscaleSkipped;

  /// Dernière feuille incomplète (FT-017) ; `null` : pleine ou sans PDF.
  final SheetFill? sheetFill;

  /// Arts MPC Autofill que le jeu n'a pas ici (FT-138, H2) ; un seul
  /// avertissement les compte tous.
  final int mpcUnavailable;

  int get count =>
      unrecognized.length +
      notFound.length +
      (upscaleSkipped != null ? 1 : 0) +
      (sheetFill != null ? 1 : 0) +
      (mpcUnavailable > 0 ? 1 : 0);

  bool get isEmpty => count == 0;

  /// Les mêmes avertissements sans l'upscale ignoré : sur mobile et sur le
  /// web, le moteur n'existe pas, le signaler ne sert à rien (FT-088).
  ForgeWarnings get withoutUpscale => ForgeWarnings(
    unrecognized: unrecognized,
    notFound: notFound,
    sheetFill: sheetFill,
    mpcUnavailable: mpcUnavailable,
  );

  ForgeWarnings copyWith({
    List<UnrecognizedLine>? unrecognized,
    List<NotFoundCard>? notFound,
    UpscaleSkipReason? upscaleSkipped,
    Object? sheetFill = _unset,
    int? mpcUnavailable,
  }) => ForgeWarnings(
    unrecognized: unrecognized ?? this.unrecognized,
    notFound: notFound ?? this.notFound,
    upscaleSkipped: upscaleSkipped ?? this.upscaleSkipped,
    sheetFill: sheetFill == _unset ? this.sheetFill : sheetFill as SheetFill?,
    mpcUnavailable: mpcUnavailable ?? this.mpcUnavailable,
  );

  @override
  List<Object?> get props => [
    unrecognized,
    notFound,
    upscaleSkipped,
    sheetFill,
    mpcUnavailable,
  ];
}
