import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import 'riftbound_source.dart';

/// La recherche Riftbound (FT-140 AC-5) : dans le catalogue embarqué de
/// [source], sans réseau, en anglais, sa seule langue.
class RiftboundCardSearch implements CardSearch {
  RiftboundCardSearch({required this.source});

  final RiftboundSource source;

  late final Future<List<CardSuggestion>> _names = source.names();

  @override
  Future<void> prepare({required CardLanguage language}) => _names;

  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async => rankSuggestions(await _names, query, alphabetical: true);
}
