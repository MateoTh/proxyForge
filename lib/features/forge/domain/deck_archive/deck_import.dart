import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../decklist_rewriter.dart';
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
}) async {
  final names = persoNames(decklist);
  final missing = [
    for (final name in names)
      if (library.byName(name) == null) name,
  ];
  if (missing.isNotEmpty) {
    throw DeckArchiveException(DeckArchiveError.missingDesigns, names: missing);
  }
  return DeckArchive(
    game: game,
    decklist: decklist,
    designs: [
      for (final name in names)
        if (library.byName(name) case final d?)
          ArchivedDesign(
            name: d.name,
            identity: d.identity,
            cardName: d.cardName,
            front: await store.readImage(d.frontPath),
            back: switch (d.backPath) {
              final back? => await store.readImage(back),
              null => null,
            },
            size: d.size,
          ),
    ],
    app: app,
    createdAt: createdAt,
  );
}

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
) async => DeckImportPlan(
  game: archive.game,
  decklist: archive.decklist,
  items: [
    for (final incoming in archive.designs)
      switch (library.byName(incoming.name)) {
        null => DesignImportItem(
          incoming: incoming,
          action: DesignImportAction.add,
        ),
        final existing => DesignImportItem(
          incoming: incoming,
          action: await _sameDesign(existing, incoming, store)
              ? DesignImportAction.reuse
              : DesignImportAction.conflict,
          existing: existing,
        ),
      },
  ],
);

/// Même carte et mêmes images (octets) ; une image illisible chez moi
/// compte comme différente.
Future<bool> _sameDesign(
  Design mine,
  ArchivedDesign theirs,
  DesignStore store,
) async {
  if (mine.identity != theirs.identity) return false;
  if ((mine.backPath == null) != (theirs.back == null)) return false;
  try {
    if (!_equal(await store.readImage(mine.frontPath), theirs.front)) {
      return false;
    }
    final back = mine.backPath;
    return back == null || _equal(await store.readImage(back), theirs.back!);
  } on Object {
    return false;
  }
}

bool _equal(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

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
String proposedName(String name, DesignLibrary library, DeckImportPlan plan) {
  final incoming = {
    for (final i in plan.items) DesignLibrary.normalize(i.incoming.name),
  };
  bool taken(String n) =>
      library.byName(n) != null ||
      incoming.contains(DesignLibrary.normalize(n));
  if (!taken(name)) return name;
  for (var i = 2; ; i++) {
    final candidate = '$name $i';
    if (!taken(candidate)) return candidate;
  }
}

/// Les choix invalides, par nom de design du ZIP ; vide : tout est prêt.
Map<String, ResolutionError> resolutionErrors(
  DeckImportPlan plan,
  Map<String, ConflictResolution> resolutions,
  DesignLibrary library,
) {
  final incoming = {
    for (final i in plan.items) DesignLibrary.normalize(i.incoming.name),
  };
  final chosen = <String>{};
  final errors = <String, ResolutionError>{};
  for (final item in plan.conflicts) {
    final name = item.incoming.name;
    final resolution = resolutions[name];
    final error = switch (resolution?.choice) {
      null => ResolutionError.missing,
      ConflictChoice.replace => null,
      ConflictChoice.keepMine =>
        item.existing!.identity == item.incoming.identity
            ? null
            : ResolutionError.otherCard,
      ConflictChoice.rename => switch (library.nameError(
        resolution!.newName!,
      )) {
        DesignNameError.empty => ResolutionError.nameEmpty,
        DesignNameError.bracket => ResolutionError.nameBracket,
        DesignNameError.taken => ResolutionError.nameTaken,
        null =>
          incoming.contains(DesignLibrary.normalize(resolution.newName!)) ||
                  !chosen.add(DesignLibrary.normalize(resolution.newName!))
              ? ResolutionError.nameTaken
              : null,
      },
    };
    if (error != null) errors[name] = error;
  }
  return errors;
}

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
) async {
  if (resolutionErrors(plan, resolutions, library).isNotEmpty) {
    throw StateError('Conflits non résolus');
  }
  var decklist = plan.decklist;
  final added = <Design>[];
  final replaced = <Design>[];
  final toReplace = <DesignImportItem>[];
  var reused = 0;

  Future<Design> add(ArchivedDesign d, String name) => store.addPng(
    name: name,
    identity: d.identity,
    cardName: d.cardName,
    game: plan.game,
    front: d.front,
    back: d.back,
    size: d.size,
  );

  try {
    for (final item in plan.items) {
      final incoming = item.incoming;
      switch (item.action) {
        case DesignImportAction.reuse:
          reused++;
        case DesignImportAction.add:
          added.add(await add(incoming, incoming.name));
        case DesignImportAction.conflict:
          final resolution = resolutions[incoming.name]!;
          switch (resolution.choice) {
            case ConflictChoice.keepMine:
              reused++;
            case ConflictChoice.replace:
              toReplace.add(item);
            case ConflictChoice.rename:
              final name = resolution.newName!.trim();
              added.add(await add(incoming, name));
              decklist = rewriteDesignName(
                decklist,
                from: incoming.name,
                to: name,
              );
          }
      }
    }
    // Les remplacements en dernier : ils touchent mes designs existants.
    for (final item in toReplace) {
      final d = item.incoming;
      replaced.add(
        await store.replaceWithPng(
          item.existing!,
          identity: d.identity,
          cardName: d.cardName,
          game: plan.game,
          front: d.front,
          back: d.back,
          size: d.size,
        ),
      );
    }
  } on Object {
    for (final d in added) {
      try {
        await store.remove(d);
      } on Object {
        // Retrait au mieux : l'erreur d'origine est celle à montrer.
      }
    }
    rethrow;
  }
  return DeckImportResult(
    game: plan.game,
    decklist: decklist,
    added: added,
    replaced: replaced,
    reused: reused,
  );
}
