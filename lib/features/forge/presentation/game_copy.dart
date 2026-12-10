import '../domain/game/game_id.dart';
import 'game_presentation.dart';

// FT-114 : les textes qui changent avec le jeu (maquette
// `refs/multi-jeux/maquette` § 6). Tout le reste est commun.

/// Titre de l'accueil, première et dernière ligne ; le nom du jeu est entre
/// les deux.
const String gameTitleLead = 'Vos proxies';
const String gameTitleAccent = 'prêts à imprimer.';

/// AC-10 : la bulle du premier lancement (K14, K15).
const String gameIntroTitle = 'Nouveau : Pokémon';
const String gameIntroBody =
    'proxyforge sait maintenant forger d’autres jeux. Changez de jeu ici, '
    'quand vous voulez.';
const String gameIntroDismiss = 'Compris';

/// Libellé du sélecteur pour les lecteurs d'écran.
String gamePickerLabel(GameId game) =>
    'Jeu : ${gameCopy(game).name}. Changer de jeu';

/// AC-7, K5 : la liste est d'un autre jeu.
String wrongGameLine(GameId current, GameId other) =>
    'Aucune carte reconnue en ${gameCopy(current).name} : ces lignes sont au '
    'format ${gameCopy(other).name}.';
String backToGameLabel(GameId game) => 'Revenir à ${gameCopy(game).name}';
const String clearFieldLabel = 'Vider le champ';

/// AC-7, K6 : un autre jeu lit mieux la liste.
String otherGameLine(GameId game) =>
    'Cette decklist est au format ${gameCopy(game).name}.';
String switchToGameLabel(GameId game) => 'Passer à ${gameCopy(game).name}';

class GameCopy {
  const GameCopy({
    required this.name,
    required this.source,
    required this.exampleLines,
    required this.formatHelp,
    required this.formatHelpShort,
    required this.lineExample,
    required this.trademark,
    required this.exampleDecklist,
    this.imageSource,
    this.languageNote,
    this.dropExtension = '.txt',
  });

  static const magic = GameCopy(
    name: 'Magic',
    source: 'Scryfall',
    exampleLines:
        '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162',
    formatHelp: 'Une carte par ligne : quantité, nom, (SET) et numéro.',
    formatHelpShort: 'Une carte par ligne.',
    lineExample: '4 Lightning Bolt (2ED) 162',
    trademark:
        "Magic: The Gathering est une marque de Wizards of the Coast ; "
        "proxyforge n'y est pas affilié.",
    exampleDecklist:
        '1 Kambal, Profiteering Mayor (OTJ) 211\n'
        '1 Swords to Plowshares (WHO) 212\n'
        '1 Invasion of Tolvada (MOM) 241\n'
        '1 Skyclave Apparition (ZNR) 39\n'
        '1 Sol Ring (C21) 263\n'
        '1 Arcane Signet (C20) 237\n'
        '11 Plains (OTJ) 272\n'
        '8 Swamp (OTJ) 274',
  );

  static const pokemon = GameCopy(
    name: 'Pokémon',
    source: 'TCGdex',
    exampleLines: '3 Charizard ex OBF 125\n4 Arven SVI 166',
    formatHelp:
        'Une carte par ligne : quantité, nom, extension, numéro. L’export de '
        'Pokémon TCG Live se colle tel quel.',
    formatHelpShort: 'Une carte par ligne.',
    lineExample: '3 Charizard ex OBF 125',
    trademark:
        'Pokémon est une marque de The Pokémon Company, Nintendo, Creatures '
        "Inc. et GAME FREAK inc. ; proxyforge n'y est pas affilié.",
    // Maquette § 7 : un export de Pokémon TCG Live.
    exampleDecklist:
        'Pokémon: 5\n'
        '3 Charizard ex OBF 125\n'
        '2 Pidgeot ex OBF 164\n'
        'Trainer: 8\n'
        '4 Arven SVI 166\n'
        '4 Rare Candy SVI 191\n'
        'Energy: 6\n'
        '6 Basic Fire Energy SVE 2',
  );

  /// Nom du jeu, dans le titre et la liste du sélecteur.
  final String name;

  /// Source des cartes et des images (« Scryfall », « TCGdex »).
  final String source;

  /// Deux lignes d'exemple de l'aide du champ.
  final String exampleLines;

  /// Dernière ligne de l'aide du champ (desktop, web large) et sa forme
  /// courte (téléphone).
  final String formatHelp;
  final String formatHelpShort;

  /// Une ligne bien formée, citée par « Aucune carte reconnue ».
  final String lineExample;

  /// Fin de la mention légale.
  final String trademark;

  /// Deck de « Essayer avec un exemple » (AC-6).
  final String exampleDecklist;

  /// EN-007 : source des images quand ce n'est pas [source] (« Ravensburger »
  /// pour Lorcana) ; `null` : la même.
  final String? imageSource;

  /// EN-007 : une phrase sur les langues du jeu, là où l'app en parle ;
  /// `null` : rien à dire.
  final String? languageNote;

  /// EN-007 : extension du fichier de decklist qu'on dépose (« .ydk » pour
  /// Yu-Gi-Oh!).
  final String dropExtension;

  /// « Images et données : Scryfall. » ou, à deux sources, « Données :
  /// LorcanaJSON. Images : Ravensburger. »
  String get credit => imageSource == null
      ? 'Images et données : $source.'
      : 'Données : $source. Images : $imageSource.';

  /// Aide du champ Decklist.
  String get placeholder => '$exampleLines\n…\n$formatHelp';
  String get placeholderShort => '$exampleLines\n…\n$formatHelpShort';

  /// « … seul Scryfall est contacté. »
  String get onlySource => imageSource == null
      ? 'seul $source est contacté.'
      : 'seuls $source et $imageSource sont contactés.';

  String get mentionLong =>
      'Proxies pour un usage personnel — jouer entre amis, tester un deck —, '
      'pas pour la revente. $credit $trademark';

  String get mentionShort =>
      'Usage personnel, pas de revente. $credit $trademark';

  /// Étape 2 de la forge.
  String get resolveStep => 'Résolution $source';

  /// Retour depuis un design perso.
  String get revertLabel => 'Revenir à $source';

  /// Section des cartes introuvables.
  String get notFoundTitle => 'Introuvables sur $source';
  String get notFoundTitleOne => 'Introuvable sur $source';
}

/// Les textes du jeu [game], lus au registre de présentation (EN-007).
GameCopy gameCopy(GameId game) => gamePresentation(game).copy;
