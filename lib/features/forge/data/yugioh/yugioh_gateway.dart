import 'package:equatable/equatable.dart';

/// Un artwork d'une carte Yu-Gi-Oh! (FT-118) : ce qui le désigne, son image
/// d'impression et sa vignette. [width] : largeur de l'image en pixels quand
/// la source la donne (Yugipedia), `null` sinon (YGOPRODeck : 813 partout).
class YugiohArtwork extends Equatable {
  const YugiohArtwork({
    required this.passcode,
    required this.image,
    required this.thumbnail,
    this.width,
    this.set = 'ygo',
  });

  /// Extension conventionnelle de la désignation : `ygo` pour un passcode
  /// (YGOPRODeck), `art` pour un artwork de Yugipedia.
  final String set;

  /// Ce qui désigne l'artwork dans la decklist : son passcode, sans zéros de
  /// tête (YGOPRODeck), ou `<page>.<n>`, l'artwork n° n de la page Yugipedia
  /// (`<page>.0` : son image principale).
  final String passcode;
  final Uri image;
  final Uri thumbnail;
  final int? width;

  @override
  List<Object?> get props => [set, passcode, image, thumbnail, width];
}

/// Une carte Yu-Gi-Oh! normalisée, quelle que soit la source.
class YugiohCard extends Equatable {
  const YugiohCard({
    required this.passcode,
    required this.name,
    required this.type,
    required this.artworks,
    this.localName,
    this.queries = const [],
  });

  /// Passcode rendu par la source pour cette réponse.
  final String passcode;

  /// Nom anglais.
  final String name;

  /// « Normal Monster », « Token »… ; vide si la source ne le dit pas.
  final String type;

  /// Au moins un, le premier par défaut.
  final List<YugiohArtwork> artworks;

  /// Nom dans la langue de la question (recherche en français), `null` en
  /// anglais.
  final String? localName;

  /// Les questions (passcodes ou noms, tels qu'envoyés) auxquelles cette
  /// carte répond, quand la source le dit (redirections de Yugipedia).
  final List<String> queries;

  @override
  List<Object?> get props => [
    passcode,
    name,
    type,
    artworks,
    localName,
    queries,
  ];
}

/// Port de données : une source de cartes Yu-Gi-Oh! (FT-118), réponses
/// normalisées. YGOPRODeck sur desktop et mobile, Yugipedia sur le web. Une
/// carte inconnue est omise. Lève un `SourceError` sur réseau coupé, 5xx,
/// délai dépassé ou refus de la source.
abstract interface class YugiohGateway {
  /// Les cartes désignées par [passcodes] (celui d'un artwork compris).
  Future<List<YugiohCard>> cardsByPasscode(List<String> passcodes);

  /// Les cartes nommées [names], casse ignorée ; [french] : noms français.
  Future<List<YugiohCard>> cardsByName(
    List<String> names, {
    bool french = false,
  });
}

/// Port facultatif : une source qui ne rend pas tous les artworks avec la
/// carte (Yugipedia : il faut lire sa page) les donne ici, à la demande.
abstract interface class YugiohArtworkSource {
  /// Les artworks de [card], dans l'ordre de la source ; `[]` si la source
  /// n'en liste aucun.
  Future<List<YugiohArtwork>> artworksOf(YugiohCard card);
}
