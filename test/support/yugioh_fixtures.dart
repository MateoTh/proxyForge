import 'dart:convert';
import 'dart:io';

import 'package:proxyforge/features/forge/data/yugioh/yugioh_card_mapper.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

/// FT-118 : YGOPRODeck rejoué depuis `test/fixtures/yugioh/ygoprodeck`
/// (réponses de `cardinfo.php` capturées le 2026-12-10, réduites aux champs
/// lus), à travers le mapper de production.
///
/// Comme la vraie API : `?id=` rend la carte avec le seul artwork demandé,
/// `?name=` la carte avec tous ses artworks, `&language=fr` cherche le nom
/// français ; une carte inconnue est omise.
class FixtureYgoprodeck implements YugiohGateway {
  FixtureYgoprodeck({this.extra = const [], this.error});

  static const String dir = 'test/fixtures/yugioh/ygoprodeck';

  /// Cartes ajoutées à la base de fixtures (par nom).
  final List<YugiohCard> extra;

  /// Levée par toute requête (réseau coupé).
  final SourceError? error;

  /// Une ligne par appel : `id=a,b`, `name=A|B`, `fr=A|B`.
  final List<String> requests = [];

  static List<YugiohCard> cards(String file) =>
      ygoprodeckCards(jsonDecode(File('$dir/$file.json').readAsStringSync()));

  late final List<YugiohCard> _byId = [
    ...cards('ids_ycs'),
    ...cards('id_46986415'),
  ];

  late final List<YugiohCard> _byName = [
    ...cards('name_dark-magician'),
    ...cards('names_exemple'),
    ...cards('name_sheep-token'),
    ...cards('ids_ycs'),
    ...extra,
  ];

  late final List<YugiohCard> _french = cards('names_fr');

  @override
  Future<List<YugiohCard>> cardsByPasscode(List<String> passcodes) async {
    requests.add('id=${passcodes.join(',')}');
    if (error case final e?) throw e;
    final wanted = passcodes.map(YugiohDeckParser.normalizePasscode).toSet();
    final captured = [
      for (final c in _byId)
        if (wanted.remove(c.passcode)) c,
    ];
    // Un passcode qui n'a pas sa capture `?id=` : comme l'API, la carte
    // réduite à l'artwork demandé.
    return [
      ...captured,
      for (final c in _byName)
        for (final a in c.artworks)
          if (wanted.remove(a.passcode))
            YugiohCard(
              passcode: a.passcode,
              name: c.name,
              type: c.type,
              artworks: [a],
            ),
    ];
  }

  @override
  Future<List<YugiohCard>> cardsByName(
    List<String> names, {
    bool french = false,
  }) async {
    requests.add('${french ? 'fr' : 'name'}=${names.join('|')}');
    if (error case final e?) throw e;
    final wanted = names.map((n) => n.toLowerCase()).toSet();
    final seen = <String>{};
    return [
      for (final c in french ? _french : _byName)
        if (wanted.contains((french ? c.localName! : c.name).toLowerCase()) &&
            seen.add(c.name))
          c,
    ];
  }
}

/// Les 41 passcodes distincts du deck de fixture, dans l'ordre du `.ydk`.
List<String> ycsPasscodes() => const YugiohDeckParser()
    .parse(
      File('test/fixtures/yugioh/ycs_santiago_748906.ydk').readAsStringSync(),
    )
    .entries
    .map((e) => e.number!)
    .toList();
