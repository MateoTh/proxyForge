import '../models/card_language.dart';
import '../models/card_suggestion.dart';

/// Port : chercher une carte par le début de son nom (FT-140). Lève un
/// `SourceError` quand la source ne répond pas.
abstract interface class CardSearch {
  /// Le champ vient d'être touché : une source qui cherche dans une liste la
  /// charge ici. Un échec se dira à la recherche.
  Future<void> prepare({required CardLanguage language});

  /// Les cartes dont le nom commence par [query], en anglais ou en
  /// [language] si le jeu la sert, la meilleure d'abord ; `[]` si aucune.
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  });
}

/// Une recherche qui ne connaît l'image grande d'une carte qu'en la
/// demandant à part (FT-140 AC-18).
abstract interface class LateCardImages {
  /// L'image de [card] ; `null` : aucune, ou la source ne répond pas.
  Future<Uri?> imageOf(CardSuggestion card);
}
