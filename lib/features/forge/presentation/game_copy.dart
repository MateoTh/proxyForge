import '../../../l10n/app_strings.dart';
import '../../../l10n/fr/game_texts_fr.dart';
import '../domain/game/game_id.dart';
import '../domain/models/display_language.dart';
import 'game_presentation.dart';
export '../../../l10n/fr/game_copy_fr.dart';

// FT-114 : les textes qui changent avec le jeu (maquette
// `refs/multi-jeux/maquette` § 6). Tout le reste est commun.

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
    this.language = DisplayLanguage.fr,
  });

  /// FT-130 : les mêmes données dans une autre langue — seules les phrases
  /// changent (aide du champ, mention de marque, note de langue) ; le nom
  /// de la source aussi quand c'est un mot (« la source » de One Piece).
  GameCopy translated({
    required DisplayLanguage language,
    required String formatHelp,
    required String formatHelpShort,
    required String trademark,
    String? source,
    String? languageNote,
  }) => GameCopy(
    name: name,
    source: source ?? this.source,
    exampleLines: exampleLines,
    formatHelp: formatHelp,
    formatHelpShort: formatHelpShort,
    lineExample: lineExample,
    trademark: trademark,
    exampleDecklist: exampleDecklist,
    imageSource: imageSource,
    languageNote: languageNote ?? this.languageNote,
    dropExtension: dropExtension,
    language: language,
  );

  /// FT-130 : la langue de ces textes ; les phrases composées ([credit],
  /// [mentionLong]…) viennent de `AppStrings` dans cette langue.
  final DisplayLanguage language;

  AppStrings get _strings => AppStrings.forLanguage(language);

  static const magic = GameCopy(
    name: 'Magic',
    source: 'Scryfall',
    exampleLines:
        '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162',
    formatHelp: GameTextsFr.magicFormatHelp,
    formatHelpShort: GameTextsFr.oneCardPerLine,
    lineExample: '4 Lightning Bolt (2ED) 162',
    trademark: GameTextsFr.magicTrademark,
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
    formatHelp: GameTextsFr.pokemonFormatHelp,
    formatHelpShort: GameTextsFr.oneCardPerLine,
    lineExample: '3 Charizard ex OBF 125',
    trademark: GameTextsFr.pokemonTrademark,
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
  String get credit => _strings.gameCredit(this);

  /// Aide du champ Decklist.
  String get placeholder => '$exampleLines\n…\n$formatHelp';
  String get placeholderShort => '$exampleLines\n…\n$formatHelpShort';

  /// « … seul Scryfall est contacté. »
  String get onlySource => _strings.gameOnlySource(this);

  String get mentionLong => _strings.gameMentionLong(this);

  String get mentionShort => _strings.gameMentionShort(this);

  /// Étape 2 de la forge.
  String get resolveStep => _strings.gameResolveStep(this);

  /// Retour depuis un design perso.
  String get revertLabel => _strings.gameRevertLabel(this);

  /// Section des cartes introuvables.
  String get notFoundTitle => _strings.gameNotFoundTitle(this);
  String get notFoundTitleOne => _strings.gameNotFoundTitleOne(this);
}

/// Les textes du jeu [game], lus au registre de présentation (EN-007), en
/// français.
GameCopy gameCopy(GameId game) => gamePresentation(game).copy;

/// FT-130 : les textes du jeu [game] dans la langue [language].
GameCopy gameCopyIn(GameId game, DisplayLanguage language) =>
    gamePresentation(game).copyFor(language);
