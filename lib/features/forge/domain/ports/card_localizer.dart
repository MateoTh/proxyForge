import '../language_binding.dart';
import '../models/card_language.dart';
import '../models/deck_entry.dart';
import '../models/resolved_card.dart';

/// Port : chaque ligne de la decklist dans sa langue voulue (FT-079), repli
/// anglais signalé (EN-006 : derrière le jeu ; Magic passe par Scryfall et
/// Gatherer).
abstract interface class CardLocalizer {
  /// [onProgress] ne compte que les requêtes à faire : `(0, n)` d'abord,
  /// rien du tout quand tout est déjà connu. [withScans] : images hors de la
  /// source principale quand le jeu en a (Gatherer pour Magic).
  Future<LanguageBinding> localize(
    List<DeckEntry> entries,
    Map<CardKey, ResolvedCard> resolved, {
    required CardLanguage preferred,
    void Function(int done, int total)? onProgress,
    bool withScans = true,
  });
}
