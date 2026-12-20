// FT-130 : le français de l'app, déplacé tel quel depuis
// features/forge/presentation/game_copy.dart (I1 : au caractère près).
import '../../features/forge/domain/game/game_id.dart';
import '../../features/forge/presentation/game_copy.dart';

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

// --- Phrases composées de GameCopy (FT-130 : corps des getters, déplacés) ---

/// « Images et données : Scryfall. » ou, à deux sources, « Données :
/// LorcanaJSON. Images : Ravensburger. »
String gameCredit(GameCopy copy) => copy.imageSource == null
    ? 'Images et données : ${copy.source}.'
    : 'Données : ${copy.source}. Images : ${copy.imageSource}.';

/// « … seul Scryfall est contacté. »
String gameOnlySource(GameCopy copy) => copy.imageSource == null
    ? 'seul ${copy.source} est contacté.'
    : 'seuls ${copy.source} et ${copy.imageSource} sont contactés.';

/// FT-130 (décision de Matéo du 2026-12-20) : la mention ne dit plus « pas
/// pour la revente », mais « pas comme des cartes authentiques ».
String gameMentionLong(GameCopy copy) =>
    'Proxies pour jouer et tester un deck. Ils ne doivent pas être vendus '
    'comme des cartes authentiques. ${copy.credit} ${copy.trademark}';

String gameMentionShort(GameCopy copy) =>
    'Proxies, à ne pas vendre comme cartes authentiques. '
    '${copy.credit} ${copy.trademark}';

/// Étape 2 de la forge.
String gameResolveStep(GameCopy copy) => 'Résolution ${copy.source}';

/// Retour depuis un design perso.
String gameRevertLabel(GameCopy copy) => 'Revenir à ${copy.source}';

/// Section des cartes introuvables.
String gameNotFoundTitle(GameCopy copy) => 'Introuvables sur ${copy.source}';
String gameNotFoundTitleOne(GameCopy copy) => 'Introuvable sur ${copy.source}';
