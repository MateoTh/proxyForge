import 'package:equatable/equatable.dart';

import '../design_library.dart';
import '../game/game_id.dart';
import '../models/design.dart';
import '../ports/design_store.dart';
import 'deck_archive.dart';

/// Rassemble le deck à exporter (FT-121) : la decklist telle que la copie
/// « Copier la decklist » et les designs qu'elle cite, lus dans [store].
/// Un `[perso: nom]` absent de [library] lève
/// [DeckArchiveError.missingDesigns] : on ne produit pas un ZIP
/// inimportable.
Future<DeckArchive> collectDeckArchive({
  required String decklist,
  required GameId game,
  required DesignLibrary library,
  required DesignStore store,
  String app = '',
  DateTime? createdAt,
}) async => throw UnimplementedError();

/// Sort d'un design du ZIP face à Mes designs.
enum DesignImportAction {
  /// Nom libre : le design est ajouté.
  add,

  /// Même nom, même carte, mêmes images : le mien sert, rien n'est écrit.
  reuse,

  /// Même nom, autre carte ou autre image : à résoudre (dialogue).
  conflict,
}

class DesignImportItem extends Equatable {
  const DesignImportItem({
    required this.incoming,
    required this.action,
    this.existing,
  });

  final ArchivedDesign incoming;
  final DesignImportAction action;

  /// Le design de Mes designs du même nom (réutilisation, conflit).
  final Design? existing;

  @override
  List<Object?> get props => [incoming, action, existing];
}

class DeckImportPlan extends Equatable {
  const DeckImportPlan({
    required this.game,
    required this.decklist,
    required this.items,
  });

  final GameId game;
  final String decklist;
  final List<DesignImportItem> items;

  List<DesignImportItem> get conflicts => [
    for (final i in items)
      if (i.action == DesignImportAction.conflict) i,
  ];

  @override
  List<Object?> get props => [game, decklist, items];
}

/// Classe chaque design du ZIP (FT-121) : ajout, réutilisation ou conflit.
/// Ne lit que les images des designs de même nom, sans rien écrire.
Future<DeckImportPlan> planDeckImport(
  DeckArchive archive,
  DesignLibrary library,
  DesignStore store,
) async => throw UnimplementedError();

enum ConflictChoice {
  /// Le design du ZIP prend [ConflictResolution.newName] ; la decklist suit.
  rename,

  /// Mon design garde son nom et prend la carte et les images du ZIP.
  replace,

  /// Le deck utilise mon design ; seulement sur la même carte.
  keepMine,
}

class ConflictResolution extends Equatable {
  const ConflictResolution.rename(String this.newName)
    : choice = ConflictChoice.rename;
  const ConflictResolution.replace()
    : choice = ConflictChoice.replace,
      newName = null;
  const ConflictResolution.keepMine()
    : choice = ConflictChoice.keepMine,
      newName = null;

  final ConflictChoice choice;
  final String? newName;

  @override
  List<Object?> get props => [choice, newName];
}

enum ResolutionError {
  /// Conflit sans choix.
  missing,
  nameEmpty,
  nameBracket,

  /// Nouveau nom pris dans Mes designs ou par un autre design du ZIP.
  nameTaken,

  /// « Garder le mien » alors que le mien est sur une autre carte.
  otherCard,
}

/// Nom proposé pour renommer [name] : libre dans [library] et parmi les
/// noms du ZIP (`Nom 2`, `Nom 3`…, comme `DesignLibrary.uniqueName`).
String proposedName(String name, DesignLibrary library, DeckImportPlan plan) =>
    throw UnimplementedError();

/// Les choix invalides, par nom de design du ZIP ; vide : tout est prêt.
Map<String, ResolutionError> resolutionErrors(
  DeckImportPlan plan,
  Map<String, ConflictResolution> resolutions,
  DesignLibrary library,
) => throw UnimplementedError();

class DeckImportResult extends Equatable {
  const DeckImportResult({
    required this.game,
    required this.decklist,
    required this.added,
    required this.replaced,
    required this.reused,
  });

  final GameId game;

  /// La decklist à charger, renommages appliqués.
  final String decklist;
  final List<Design> added;
  final List<Design> replaced;

  /// Designs du ZIP servis par les miens (même image, ou « garder le mien »).
  final int reused;

  @override
  List<Object?> get props => [game, decklist, added, replaced, reused];
}

/// Écrit les designs (FT-121) et rend la decklist finale. Lève
/// `StateError` si [resolutionErrors] n'est pas vide. Une écriture qui
/// échoue retire les designs déjà ajoutés par cet import, puis relance.
Future<DeckImportResult> applyDeckImport(
  DeckImportPlan plan,
  Map<String, ConflictResolution> resolutions,
  DesignLibrary library,
  DesignStore store,
) async => throw UnimplementedError();
