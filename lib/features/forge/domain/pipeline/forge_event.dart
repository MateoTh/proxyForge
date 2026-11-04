import 'package:equatable/equatable.dart';

import '../design_binding.dart';
import '../language_binding.dart';
import '../models/decklist_parse_result.dart';
import '../models/forge_failure.dart';
import '../models/forge_settings.dart';
import '../models/pdf_result.dart';
import '../models/print_plan.dart';

/// Contrat pipeline → présentation (FT-002 § Contrat `ForgeEvent`).
/// L'orchestrateur réel (FT-007) émet exactement ces événements.
sealed class ForgeEvent extends Equatable {
  const ForgeEvent();
}

class ParseCompleted extends ForgeEvent {
  const ParseCompleted({
    required this.lineCount,
    required this.cardCount,
    required this.unrecognized,
  });

  /// Lignes reconnues.
  final int lineCount;

  /// Σ des quantités.
  final int cardCount;
  final List<UnrecognizedLine> unrecognized;

  @override
  List<Object?> get props => [lineCount, cardCount, unrecognized];
}

class ResolveProgress extends ForgeEvent {
  const ResolveProgress({
    required this.uniqueCount,
    required this.batchIndex,
    required this.batchCount,
  });

  final int uniqueCount;

  /// 1-based.
  final int batchIndex;
  final int batchCount;

  @override
  List<Object?> get props => [uniqueCount, batchIndex, batchCount];
}

/// Carte demandée que Scryfall n'a pas trouvée.
class NotFoundCard extends Equatable {
  const NotFoundCard({required this.name, this.setCode, this.number});

  /// Nom tel qu'écrit dans la decklist.
  final String name;
  final String? setCode;
  final String? number;

  @override
  List<Object?> get props => [name, setCode, number];
}

class ResolveCompleted extends ForgeEvent {
  const ResolveCompleted({
    required this.notFound,
    this.tokenCount = 0,
    this.missingDesigns = const [],
    this.languageFallbacks = const [],
  });

  final List<NotFoundCard> notFound;

  /// Lignes `[perso: <nom>]` sans image (FT-077), imprimées depuis Scryfall.
  final List<MissingDesign> missingDesigns;

  /// Lignes restées en anglais faute d'impression dans leur langue (FT-079).
  final List<LanguageFallback> languageFallbacks;

  /// Jetons détectés et ajoutés automatiquement (FT-021) ; `0` quand la
  /// decklist porte sa propre section `// Jetons`.
  final int tokenCount;

  @override
  List<Object?> get props => [
    notFound,
    tokenCount,
    missingDesigns,
    languageFallbacks,
  ];
}

class DownloadProgress extends ForgeEvent {
  const DownloadProgress({
    required this.done,
    required this.total,
    required this.cacheHits,
  });

  final int done;
  final int total;
  final int cacheHits;

  @override
  List<Object?> get props => [done, total, cacheHits];
}

class UpscaleStarted extends ForgeEvent {
  const UpscaleStarted({
    required this.model,
    required this.scale,
    this.reused = 0,
  });

  final String model;
  final Scale scale;

  /// Images reprises du cache d'upscale (FT-018), non renvoyées au binaire.
  final int reused;

  @override
  List<Object?> get props => [model, scale, reused];
}

/// Progression de l'upscale (FT-014) : [done] images terminées sur [total],
/// [fraction] (0..1) de l'image en cours.
class UpscaleProgress extends ForgeEvent {
  const UpscaleProgress({
    required this.done,
    required this.total,
    required this.fraction,
  });

  final int done;
  final int total;
  final double fraction;

  @override
  List<Object?> get props => [done, total, fraction];
}

class UpscaleCompleted extends ForgeEvent {
  const UpscaleCompleted();

  @override
  List<Object?> get props => const [];
}

/// Mélange de l'illustration (FT-069) : [done] faces sur [total], à
/// [percent] % ; émis à 0 puis après chaque face.
class BlendProgress extends ForgeEvent {
  const BlendProgress({
    required this.done,
    required this.total,
    required this.percent,
  });

  final int done;
  final int total;
  final int percent;

  @override
  List<Object?> get props => [done, total, percent];
}

/// FT-043 : `skippedByUser` prime sur les autres causes — un choix
/// délibéré ne doit jamais s'afficher comme un moteur indisponible.
enum UpscaleSkipReason { notInstalled, failed, skippedByUser }

/// L'upscale n'a pas eu lieu : le pipeline continue avec les images brutes.
class UpscaleSkipped extends ForgeEvent {
  const UpscaleSkipped({required this.reason});

  final UpscaleSkipReason reason;

  @override
  List<Object?> get props => [reason];
}

class ZipStarted extends ForgeEvent {
  const ZipStarted();

  @override
  List<Object?> get props => const [];
}

class ZipCompleted extends ForgeEvent {
  const ZipCompleted({
    required this.path,
    required this.fileCount,
    required this.bytes,
  });

  final String path;
  final int fileCount;
  final int bytes;

  @override
  List<Object?> get props => [path, fileCount, bytes];
}

/// Sortie PDF (FT-011) : après le ZIP quand les deux sont demandés.
class PdfStarted extends ForgeEvent {
  const PdfStarted();

  @override
  List<Object?> get props => const [];
}

/// Images uniques converties / à convertir.
class PdfProgress extends ForgeEvent {
  const PdfProgress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  List<Object?> get props => [done, total];
}

/// Fin de l'étape PDF, **une seule fois** par run, quel que soit le nombre de
/// fichiers écrits (FT-054). Un document à `pageCount == 0` : rien à
/// imprimer, aucun fichier écrit.
class PdfCompleted extends ForgeEvent {
  const PdfCompleted({required this.documents, this.fill});

  /// Les fichiers écrits, dans l'ordre : un seul `<base>.pdf`, ou le
  /// recto-verso puis le recto (FT-054). Chacun porte son plan (hors égalité).
  final List<PdfResult> documents;

  /// Remplissage de la dernière feuille (FT-017), calculé sur le plan
  /// **complet** du run ; `null` : inconnu.
  final SheetFill? fill;

  @override
  List<Object?> get props => [documents, fill];
}

class Failed extends ForgeEvent {
  const Failed({required this.failure});

  final ForgeFailure failure;

  @override
  List<Object?> get props => [failure];
}
