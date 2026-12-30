import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_card_search.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_images.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_source.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../../../../support/riftbound_fixtures.dart';

/// FT-140 AC-5 : la recherche Riftbound, dans le vrai catalogue embarqué.
void main() {
  final catalog = realRiftboundCatalog();
  final source = RiftboundSource(catalog: () async => catalog);
  final search = RiftboundCardSearch(source: source);

  Future<List<String>> names(String query) async => [
    for (final c in await search.search(query, language: CardLanguage.en))
      c.name,
  ];

  test('AC-5 champions and legends under their written name', () async {
    final found = await names('voli');
    expect(found, contains('Volibear, Furious'));
    expect(found, contains('Volibear, Relentless Storm'));
    expect(found, [...found]..sort());
  });

  test('AC-5 no token', () async {
    final tokens = {
      for (final c in catalog.cards)
        if (c.isToken) catalog.displayName(c),
    };
    final all = await names('');
    expect(all.length, greaterThan(1000));
    expect(all.toSet().intersection(tokens), isEmpty);
  });

  test('AC-5 every name offered is a card the app finds', () async {
    for (final images in [RiftboundImages.riot, RiftboundImages.dotgg]) {
      final source = RiftboundSource(
        catalog: () async => catalog,
        images: images,
      );
      final found = await RiftboundCardSearch(source: source)
          .search('', language: CardLanguage.en);
      final result = await source.resolve([
        for (final c in found) DeckEntry(qty: 1, name: c.name),
      ]);
      expect(result.notFound, isEmpty);
      final byName = {
        for (final c in result.resolved.values) c.name: c.thumbnailUrl,
      };
      for (final c in found) {
        expect(c.thumbnailUrl, byName[c.name], reason: c.name);
        // AC-18 : la vignette est déjà l'image entière.
        expect(c.imageUrl, c.thumbnailUrl, reason: c.name);
      }
    }
  });
}
