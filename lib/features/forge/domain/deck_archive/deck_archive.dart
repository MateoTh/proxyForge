import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../design_library.dart';
import '../game/game_id.dart';
import '../models/design.dart';

/// Format d'un deck complet en ZIP (FT-121) : `manifest.json`,
/// `decklist.txt` et les images des designs perso sous `designs/`.
abstract final class DeckArchiveFormat {
  /// Valeur du champ `format` : distingue un deck proxyforge d'un autre ZIP.
  static const String name = 'proxyforge-deck';

  /// Version écrite et plus haute version lue. Incrémentée seulement quand
  /// une version antérieure de l'app ne pourrait pas lire le fichier ; un
  /// champ facultatif ajouté ne la change pas.
  static const int version = 1;

  static const String manifest = 'manifest.json';
  static const String decklist = 'decklist.txt';
  static const String designsDir = 'designs';
}

/// Limites d'un ZIP reçu (FT-121) : c'est une donnée non fiable.
class DeckArchiveLimits extends Equatable {
  const DeckArchiveLimits({
    this.maxArchiveBytes = 200 * _mb,
    this.maxEntries = 500,
    this.maxImageBytes = 25 * _mb,
    this.maxTextBytes = 1 * _mb,
    this.maxTotalBytes = 400 * _mb,
    this.maxSide = 6000,
  });

  static const int _mb = 1024 * 1024;

  final int maxArchiveBytes;
  final int maxEntries;

  /// Taille décompressée d'une image.
  final int maxImageBytes;

  /// Taille décompressée du manifeste et de la decklist.
  final int maxTextBytes;

  /// Somme des tailles décompressées lues.
  final int maxTotalBytes;

  /// Plus grand côté d'une image, en pixels.
  final int maxSide;

  @override
  List<Object?> get props => [
    maxArchiveBytes,
    maxEntries,
    maxImageBytes,
    maxTextBytes,
    maxTotalBytes,
    maxSide,
  ];
}

/// Un design perso dans un deck exporté : ce qu'il faut pour le recréer.
/// Les images sont des PNG cadrés 63:88.
class ArchivedDesign extends Equatable {
  const ArchivedDesign({
    required this.name,
    required this.identity,
    required this.cardName,
    required this.front,
    required this.size,
    this.back,
  });

  final String name;
  final String identity;
  final String cardName;
  final Uint8List front;

  /// Verso perso d'une carte double face.
  final Uint8List? back;

  /// Dimensions du recto.
  final ImageSize size;

  @override
  List<Object?> get props => [name, identity, cardName, front, back, size];
}

/// Un deck complet (FT-121), avant écriture ou après lecture d'un ZIP.
class DeckArchive extends Equatable {
  const DeckArchive({
    required this.game,
    required this.decklist,
    required this.designs,
    this.app = '',
    this.createdAt,
  });

  final GameId game;

  /// Le texte de « Copier la decklist », suffixes `[perso: nom]` compris.
  final String decklist;

  /// Les designs utilisés par la decklist, chacun une fois.
  final List<ArchivedDesign> designs;

  /// Version de l'app qui a exporté ; informatif.
  final String app;

  /// Date de l'export ; informative.
  final DateTime? createdAt;

  @override
  List<Object?> get props => [game, decklist, designs, app, createdAt];
}

/// Pourquoi un deck n'a pas pu être exporté ou lu (FT-121).
enum DeckArchiveError {
  /// Pas un ZIP lisible (en-têtes, CRC, chiffrement, compression inconnue).
  notZip,

  /// Un ZIP, mais pas un deck proxyforge (manifeste ou decklist absents).
  notProxyforge,

  /// Format plus récent que ce que l'app sait lire.
  tooRecent,

  /// Jeu inconnu ou indisponible dans cette version de l'app.
  unknownGame,

  /// Une entrée au chemin absolu, avec `..`, `\` ou un caractère de
  /// contrôle, ou en double.
  unsafePath,

  tooManyFiles,

  /// Fichier, entrée ou total décompressé au-delà des limites.
  tooLarge,

  /// Liste des designs du manifeste mal formée.
  invalidManifest,

  /// Import : la decklist cite un `[perso: nom]` absent du manifeste.
  missingDesign,

  /// Import : une image citée par le manifeste manque dans le ZIP.
  missingImage,

  /// Import : une image n'est pas un PNG / JPEG lisible au format carte.
  badImage,

  /// Export : la decklist cite un `[perso: nom]` absent de Mes designs.
  missingDesigns,
}

class DeckArchiveException implements Exception {
  const DeckArchiveException(
    this.error, {
    this.names = const [],
    this.version,
    this.detail,
    this.back = false,
  });

  final DeckArchiveError error;

  /// Designs concernés (image manquante, design manquant…).
  final List<String> names;

  /// Version lue, pour [DeckArchiveError.tooRecent].
  final int? version;

  /// L'image en défaut est le verso (« (verso) » dans le message).
  final bool back;

  /// Précision technique (nom d'entrée, jeu inconnu…), jamais montrée telle
  /// quelle.
  final String? detail;

  @override
  String toString() =>
      'DeckArchiveException(${error.name}'
      '${names.isEmpty ? '' : ', $names'}'
      '${version == null ? '' : ', v$version'}'
      '${detail == null ? '' : ', $detail'})';
}

/// Suffixe de design perso, comme le lit le parser (FT-077).
final RegExp _persoTag = RegExp(
  r'\[\s*perso\s*:\s*([^\]]*?)\s*\]',
  caseSensitive: false,
);

/// Noms des designs cités par [decklist], dans l'ordre, chacun une fois
/// (comparaison sans casse, premier libellé gardé).
List<String> persoNames(String decklist) {
  final seen = <String>{};
  final out = <String>[];
  for (final m in _persoTag.allMatches(decklist)) {
    final name = m.group(1)!;
    if (name.isEmpty) continue;
    if (seen.add(DesignLibrary.normalize(name))) out.add(name);
  }
  return out;
}
