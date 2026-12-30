import 'dart:async';

import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/name_prefix.dart';
import 'package:proxyforge/features/forge/domain/ports/card_search.dart';

/// FT-140 : une recherche scriptée. [manual] : chaque réponse attend
/// [complete] ; [down] : la source ne répond pas.
class FakeCardSearch implements CardSearch {
  FakeCardSearch([this.cards = lightCards]);

  List<CardSuggestion> cards;
  bool manual = false;
  bool down = false;

  final List<(String, CardLanguage)> asked = [];
  final List<CardLanguage> prepared = [];
  final List<Completer<void>> _pending = [];

  int get inFlight => _pending.where((c) => !c.isCompleted).length;

  void complete() => _pending.firstWhere((c) => !c.isCompleted).complete();

  @override
  Future<void> prepare({required CardLanguage language}) async =>
      prepared.add(language);

  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async {
    asked.add((query, language));
    if (manual) {
      final c = Completer<void>();
      _pending.add(c);
      await c.future;
    }
    if (down) throw const SourceNetworkError(attempts: 1, timeoutSeconds: 8);
    return rankSuggestions(cards, query);
  }
}

/// Une source qui demande l'image grande à part (AC-18).
class FakeLateCardSearch extends FakeCardSearch implements LateCardImages {
  FakeLateCardSearch([super.cards]);

  final List<String> imagesAsked = [];
  Uri? image = Uri.parse('https://c/late.jpg');

  @override
  Future<Uri?> imageOf(CardSuggestion card) async {
    imagesAsked.add(card.name);
    return image;
  }
}

/// [lightCards] avec leurs images : `<n>-s.jpg` et `<n>-l.jpg`.
final List<CardSuggestion> picturedCards = [
  for (final (i, c) in lightCards.indexed)
    CardSuggestion(
      name: c.name,
      printedName: c.printedName,
      thumbnailUrl: Uri.parse('https://c/$i-s.jpg'),
      imageUrl: Uri.parse('https://c/$i-l.jpg'),
    ),
];

CardSuggestion suggestion(String name, {String? printed}) => CardSuggestion(
  name: name,
  printedName: printed,
  thumbnailUrl: Uri.parse('https://c/${Uri.encodeComponent(name)}.jpg'),
);

/// Les cinq résultats de la maquette (RC3), et un sixième jamais montré.
const lightCards = [
  CardSuggestion(name: 'Lightning Bolt', printedName: 'Foudre'),
  CardSuggestion(name: 'Lightning Helix'),
  CardSuggestion(name: 'Lightning Greaves'),
  CardSuggestion(name: 'Lightning Strike'),
  CardSuggestion(name: 'Lightning Axe'),
  CardSuggestion(name: 'Lightning Runner'),
];
