import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/riftbound/gen_catalog.dart';
import '../support/riftbound_fixtures.dart';

/// FT-119 AC-1 : la transformation galerie officielle + index DotGG →
/// catalogue embarqué, fonction pure rejouée sur les extraits de fixture.
void main() {
  Map<String, Object?> gallery() =>
      (jsonDecode(riftboundFixture('gallery_extract.json')) as Map)
          .cast<String, Object?>();
  Object? dotgg() => jsonDecode(riftboundFixture('dotgg_extract.json'));

  /// La liste des cartes de la galerie de fixture, modifiable.
  List<Object?> items(Map<String, Object?> g) =>
      ((((g['props'] as Map)['pageProps'] as Map)['page'] as Map)['blades']
                  as List)
              .whereType<Map>()
              .firstWhere((b) => b['cards'] != null)['cards']['items']
          as List<Object?>;

  Map<String, Object?> card(Map<String, Object?> catalog, String id) =>
      (catalog['cards'] as List).cast<Map<String, Object?>>().firstWhere(
        (c) => c['id'] == id,
      );

  group('FT-119 AC-1 buildCatalog', () {
    late Map<String, Object?> catalog;

    setUp(() => catalog = buildCatalog(gallery(), dotgg(), minCards: 1));

    test('the fixture extracts give the fixture catalogue', () {
      expect(encodeCatalog(catalog), riftboundFixture('catalog_extract.json'));
    });

    test('per card: ids, set, number, names, tags, type, artist, images', () {
      expect(card(catalog, 'ogn-041-298'), {
        'id': 'ogn-041-298',
        'set': 'ogn',
        'number': '041',
        'name': 'Volibear',
        'subtitle': 'Furious',
        'tags': isNotEmpty,
        'type': 'unit',
        'supertype': 'champion',
        'artist': isNotEmpty,
        'image': matches(RegExp(r'^[0-9a-f]{40}-744x1039\.png$')),
        'w': 744,
        'h': 1039,
        'dotgg': 'OGN-041.webp',
      });
      expect(card(catalog, 'ven-155-166')['tags'], ['Yordle', 'Kennen']);
      expect(card(catalog, 'ogn-284-298')['w'], 1038);
      expect(card(catalog, 'ogn-284-298')['h'], 744);
    });

    test('the number is the one of the publicCode, lowercase, * as s', () {
      String number(String id) => card(catalog, id)['number']! as String;
      expect(number('ogn-202-298'), '202');
      expect(number('ogn-202a-298'), '202a');
      expect(number('ogn-300-star-298'), '300s');
      expect(number('rad-r04a'), 'r04a');
      expect(number('ven-sp1-006'), 'sp1');
      expect(number('unl-t02'), 't02');
    });

    test('per set: code, name, total, release rank and year', () {
      expect((catalog['sets'] as List).first, {
        'code': 'ogn',
        'name': 'Origins',
        'total': 298,
        'rank': 1,
        'year': 2025,
      });
      expect(
        [for (final s in catalog['sets'] as List) (s as Map)['code']],
        ['ogn', 'ogs', 'sfd', 'unl', 'ven', 'rad'],
      );
    });

    test('the DotGG file comes from the index, whatever its case', () {
      expect(card(catalog, 'ogn-202a-298')['dotgg'], 'OGN-202a.webp');
      expect(card(catalog, 'rad-r04a')['dotgg'], 'RAD-R04A.webp');
      expect(card(catalog, 'ogn-300-star-298')['dotgg'], 'OGN-300-STAR.webp');
      expect(card(catalog, 'unl-t06').containsKey('dotgg'), isFalse);
    });

    test('the image file carries no accountingTag', () {
      for (final c in catalog['cards'] as List) {
        expect((c as Map)['image'], isNot(contains('?')));
      }
    });
  });

  group('FT-119 AC-1 the script fails with a clear message', () {
    test('when the gallery path has changed', () {
      expect(
        () => buildCatalog({
          'props': {
            'pageProps': {'page': <String, Object?>{}},
          },
        }, dotgg()),
        throwsA(
          isA<CatalogError>().having(
            (e) => e.message,
            'message',
            contains('chemin de la galerie a changé'),
          ),
        ),
      );
    });

    test('when the page has no __NEXT_DATA__', () {
      expect(
        () => extractNextData('<html><body>Maintenance</body></html>'),
        throwsA(isA<CatalogError>()),
      );
      expect(
        extractNextData(
          '<script id="__NEXT_DATA__" type="application/json">{"a":1}</script>',
        ),
        {'a': 1},
      );
    });

    test('under 1000 cards', () {
      expect(
        () => buildCatalog(gallery(), dotgg()),
        throwsA(
          isA<CatalogError>().having(
            (e) => e.message,
            'message',
            allOf(contains('92 cartes'), contains('1000')),
          ),
        ),
      );
    });

    test('when a set is unknown (release rank to fill in)', () {
      final g = gallery();
      final first = items(g).first! as Map;
      ((first['set'] as Map)['value'] as Map)['id'] = 'XYZ';
      final blade =
          ((((g['props'] as Map)['pageProps'] as Map)['page'] as Map)['blades']
                  as List)
              .whereType<Map>()
              .firstWhere((b) => b['sets'] != null);
      ((blade['sets'] as Map)['items'] as List).add({
        'id': 'XYZ',
        'name': 'Next Set',
        'collectorNumberMax': 200,
      });
      expect(
        () => buildCatalog(g, dotgg(), minCards: 1),
        throwsA(
          isA<CatalogError>().having(
            (e) => e.message,
            'message',
            allOf(contains('XYZ'), contains('knownSets')),
          ),
        ),
      );
    });

    test('when two cards share a set and a number', () {
      final g = gallery();
      final all = items(g);
      final twin = (jsonDecode(jsonEncode(all.first)) as Map)
        ..['id'] = 'twin-of-the-first';
      all.add(twin);
      expect(
        () => buildCatalog(g, dotgg(), minCards: 1),
        throwsA(
          isA<CatalogError>().having(
            (e) => e.message,
            'message',
            contains('twin-of-the-first'),
          ),
        ),
      );
    });

    test('when the DotGG index has lost its columns', () {
      expect(
        () => buildCatalog(gallery(), {
          'names': <String>[],
          'data': <Object>[],
        }, minCards: 1),
        throwsA(isA<CatalogError>()),
      );
    });
  });
}
