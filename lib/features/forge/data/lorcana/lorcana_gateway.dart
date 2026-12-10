import 'package:equatable/equatable.dart';

import '../../domain/models/card_language.dart';

/// Le cadre d'une impression Lorcana (FT-116). `normal` : commune à
/// légendaire, celle qu'on retient par défaut.
enum LorcanaKind { normal, enchanted, epic, iconic, promo, quest }

/// Une impression Lorcana, déjà normalisée par sa passerelle (FT-116) :
/// LorcanaJSON et dreamborn.ink n'ont pas le même format, la source n'en
/// connaît qu'un.
class LorcanaCard extends Equatable {
  const LorcanaCard({
    required this.ref,
    required this.group,
    required this.number,
    required this.name,
    required this.version,
    required this.kind,
    required this.artist,
    required this.setName,
    required this.releasedAt,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.imageLang,
    required this.location,
  });

  /// Identifiant de la source, le même dans toutes ses langues.
  final String ref;

  /// Extension (`9`) ou groupe de promos (`p1`), en minuscules.
  final String group;

  /// Numéro, lettre de variante comprise, en minuscules (`53`, `4a`).
  final String number;
  final String name;

  /// `null` pour une action, une chanson ou un objet.
  final String? version;
  final LorcanaKind kind;
  final String? artist;

  /// Nom de l'extension ; « Promo P1 » pour une promo.
  final String setName;
  final DateTime releasedAt;
  final Uri imageUrl;
  final Uri thumbnailUrl;

  /// Langue de l'image : celle de l'index, sauf chez dreamborn pour une
  /// carte non traduite.
  final CardLanguage imageLang;

  /// Carte Lieu : image en portrait, tournée d'un quart de tour.
  final bool location;

  /// « Elsa - Snow Queen », « Let It Go ».
  String get fullName => version == null ? name : '$name - $version';

  /// Clé de l'impression : `9-53`, `p1-3`, `3-4a`.
  String get key => '$group-$number';

  @override
  List<Object?> get props => [
    ref,
    group,
    number,
    name,
    version,
    kind,
    artist,
    setName,
    releasedAt,
    imageUrl,
    thumbnailUrl,
    imageLang,
    location,
  ];
}

/// Port de données Lorcana (FT-116) : **toutes les cartes d'une langue**,
/// en un appel ; résolution, artworks et langues se font en mémoire. Lève un
/// `SourceError` sur réseau coupé, 5xx ou délai dépassé ; chaque langue est
/// gardée pour la session, une requête en échec ne l'est pas.
abstract interface class LorcanaGateway {
  /// « LorcanaJSON », « dreamborn.ink ».
  String get sourceName;

  /// « lorcanajson.org », « dreamborn.ink ».
  String get sourceHost;

  List<CardLanguage> get languages;

  Future<List<LorcanaCard>> cards(CardLanguage lang);
}

/// Langues proposées en Lorcana, sur les deux passerelles.
const List<CardLanguage> lorcanaLanguages = [
  CardLanguage.en,
  CardLanguage.fr,
  CardLanguage.de,
  CardLanguage.it,
];

final RegExp _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]', unicode: true);

/// Un nom complet réduit à ses lettres et chiffres, en minuscules
/// (`elsasnowqueen`) : il réunit les graphies d'une même carte (« Let it
/// Go »), les écarts entre sources et l'écriture à virgule. Sur le nom
/// anglais, c'est l'identité de la carte.
String lorcanaIdentity(String fullName) =>
    fullName.toLowerCase().replaceAll(_notLetterOrDigit, '');
