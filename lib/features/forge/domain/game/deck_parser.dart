import '../models/decklist_parse_result.dart';

/// Port : la lecture d'une decklist dans le format d'export d'un jeu
/// (EN-006). Pur, jamais d'exception : ce qui n'est pas reconnu est rendu
/// dans `unrecognized`.
abstract interface class DeckParser {
  DecklistParseResult parse(String text);
}
