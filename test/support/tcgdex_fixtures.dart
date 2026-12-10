import 'dart:convert';
import 'dart:io';

import 'package:proxyforge/features/forge/data/pokemon/tcgdex_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

/// FT-112 : TCGdex rejoué depuis `test/fixtures/pokemon/tcgdex`, capturé le
/// 2026-12-10. Fichier absent : 404 (`null` ou `[]`).
///
/// - `sets_<CODE>.json` : `/v2/en/sets?abbreviation.official=eq:<CODE>` ;
/// - `set_<id>.json` : `/v2/en/sets/<id>` ;
/// - `<langue>_<set>-<numéro>.json` : `/v2/<langue>/sets/<set>/<numéro>` ;
/// - `graphql_<nom>.json` : `cards(filters:{name:"<nom>"})`, nom en
///   minuscules, espaces en tirets.
class FixtureTcgdex implements TcgdexGateway {
  FixtureTcgdex({this.overrides = const {}, this.error});

  static const String dir = 'test/fixtures/pokemon/tcgdex';

  /// Réponses remplacées par nom de fichier (sans `.json`) ; `null` : 404.
  final Map<String, Object?> overrides;

  /// Levée par toute requête (réseau coupé).
  final SourceError? error;

  final List<String> requests = [];

  Object? _read(String name) {
    requests.add(name);
    if (error case final e?) throw e;
    if (overrides.containsKey(name)) return overrides[name];
    final file = File('$dir/$name.json');
    if (!file.existsSync()) return null;
    return jsonDecode(file.readAsStringSync());
  }

  static Map<String, Object?>? _map(Object? json) =>
      json is Map ? json.cast<String, Object?>() : null;

  @override
  Future<List<String>> setIdsForCode(String code) async {
    final json = _read('sets_$code');
    return [
      if (json is List)
        for (final s in json)
          if (s is Map && s['id'] is String) s['id'] as String,
    ];
  }

  @override
  Future<Map<String, Object?>?> set(String id) async => _map(_read('set_$id'));

  @override
  Future<Map<String, Object?>?> card(
    String lang,
    String setId,
    String number,
  ) async => _map(_read('${lang}_$setId-$number'));

  @override
  Future<List<Map<String, Object?>>> cardsNamed(String name) async {
    final json = _read(
      'graphql_${name.toLowerCase().replaceAll(' ', '-')}',
    );
    final cards = _map(json)?['data'] is Map
        ? ((json as Map)['data'] as Map)['cards']
        : null;
    return [
      if (cards is List)
        for (final c in cards)
          if (c is Map) c.cast<String, Object?>(),
    ];
  }
}

/// Une carte de fixture, modifiable (`image` retirée…).
Map<String, Object?> tcgdexCard(String name) =>
    (jsonDecode(File('${FixtureTcgdex.dir}/$name.json').readAsStringSync())
            as Map)
        .cast<String, Object?>();
