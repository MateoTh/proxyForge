import 'package:equatable/equatable.dart';

import '../../domain/deck_archive/deck_archive.dart';
import '../../domain/deck_archive/deck_import.dart';
import '../../domain/design_library.dart';
import '../../domain/game/game_id.dart';

/// Import d'un deck complet en ZIP en cours (FT-121), à l'accueil.
sealed class DeckImportStatus extends Equatable {
  const DeckImportStatus(this.fileName);

  /// Nom du fichier déposé ou choisi.
  final String fileName;
}

/// Lecture et vérification du ZIP (E5a, E5d).
class DeckImportReading extends DeckImportStatus {
  const DeckImportReading(super.fileName);

  @override
  List<Object?> get props => [fileName];
}

/// Des noms de designs existent déjà (E6) : rien n'est écrit avant
/// `resolveImport`.
class DeckImportConflicts extends DeckImportStatus {
  const DeckImportConflicts(super.fileName, this.plan, this.library);

  final DeckImportPlan plan;

  /// Mes designs au moment de la lecture (noms pris, dates de création).
  final DesignLibrary library;

  @override
  List<Object?> get props => [fileName, plan, library];
}

/// Import refusé (E7) : rien n'a été modifié. [error] `null` : écriture
/// dans Mes designs impossible.
class DeckImportFailed extends DeckImportStatus {
  const DeckImportFailed(
    super.fileName, {
    this.error,
    this.names = const [],
    this.back = false,
  });

  final DeckArchiveError? error;
  final List<String> names;

  /// L'image en défaut est le verso.
  final bool back;

  @override
  List<Object?> get props => [fileName, error, names, back];
}

/// Bandeau de l'Aperçu après un import réussi (E5b, E5c).
class DeckImportNotice extends Equatable {
  const DeckImportNotice({
    required this.added,
    required this.replaced,
    this.switchedFrom,
    this.game,
  });

  final int added;
  final int replaced;

  /// Jeu courant avant la bascule ; `null` : pas de bascule.
  final GameId? switchedFrom;

  /// Jeu du deck importé, quand il y a eu bascule.
  final GameId? game;

  @override
  List<Object?> get props => [added, replaced, switchedFrom, game];
}

/// Export du deck (FT-121, E2, E7d), dans l'Aperçu ou Terminé.
sealed class DeckExportStatus extends Equatable {
  const DeckExportStatus();
}

class DeckExportRunning extends DeckExportStatus {
  const DeckExportRunning();

  @override
  List<Object?> get props => [];
}

/// ZIP écrit (desktop) ou téléchargé (web).
class DeckExportDone extends DeckExportStatus {
  const DeckExportDone({
    required this.fileName,
    required this.path,
    required this.cards,
    required this.designs,
    required this.bytes,
  });

  final String fileName;

  /// Chemin écrit (desktop) ; le nom téléchargé sur le web.
  final String path;
  final int cards;
  final int designs;
  final int bytes;

  @override
  List<Object?> get props => [fileName, path, cards, designs, bytes];
}

/// Export refusé : la decklist cite des designs absents de Mes designs.
class DeckExportRefused extends DeckExportStatus {
  const DeckExportRefused(this.names);

  final List<String> names;

  @override
  List<Object?> get props => [names];
}

/// Échec d'écriture du fichier exporté (disque, droits).
class DeckExportFailed extends DeckExportStatus {
  const DeckExportFailed(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}
