import '../models/deck_entry.dart';
import '../models/decklist_parse_result.dart';

/// Port : la lecture d'une decklist dans le format d'export d'un jeu
/// (EN-006). Pur, jamais d'exception : ce qui n'est pas reconnu est rendu
/// dans `unrecognized`.
///
/// FT-112 : le port sait aussi **écrire** une impression dans ce format, pour
/// que le choix d'un artwork à l'Aperçu et la decklist imprimée se relisent
/// avec le même parser (` (SET) 123` pour Magic, ` SET 123` pour Pokémon).
abstract interface class DeckParser {
  DecklistParseResult parse(String text);

  /// EN-007 : le nombre de lignes de [text] qui **signent** le format de ce
  /// jeu, celles qu'aucun autre jeu n'écrirait (extension et numéro,
  /// identifiant de carte, en-tête de section propre au jeu…). Une ligne
  /// « quantité + nom » nue ne signe rien. Sert à reconnaître la decklist
  /// d'un autre jeu (`detectDeckGame`).
  int signatureCount(String text);

  /// Une ligne déjà `trim()`ée → entrée, ou `null` si non reconnue (en-têtes
  /// et commentaires compris).
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main});

  /// Le corps d'une ligne reconnue, suffixes déjà retirés, sans sa
  /// désignation d'impression : `4 Charizard ex OBF 125` → `4 Charizard ex`.
  /// Une ligne sans impression est rendue telle quelle.
  String withoutPrinting(String body);

  /// La désignation d'une impression, à coller après le nom, espace initial
  /// compris.
  String printingSuffix(String set, String number);
}
