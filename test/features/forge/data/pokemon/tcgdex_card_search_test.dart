import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/http_tcgdex_gateway.dart';
import 'package:proxyforge/features/forge/data/pokemon/tcgdex_card_search.dart';
import 'package:proxyforge/features/forge/data/pokemon/tcgdex_source.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/search_http.dart';
import '../../../../support/tcgdex_fixtures.dart';
import '../../../../support/ticker.dart';

/// FT-140 AC-2, AC-6 : la recherche Pokémon, dans la liste complète de
/// TCGdex.
void main() {
  late SearchHttpFake http;
  late TcgdexCardSearch search;

  setUp(() {
    final ticker = Ticker(DateTime(2026, 12, 30));
    http = SearchHttpFake(
      (r) => switch (r.url.path) {
        '/v2/en/cards' => 'pokemon/tcgdex/liste_en.json',
        '/v2/fr/cards' => 'pokemon/tcgdex/liste_fr.json',
        '/v2/graphql' => 'pokemon/tcgdex/liste_extensions.json',
        _ => null,
      },
    );
    search = TcgdexCardSearch(
      gateway: HttpTcgdexGateway(
        client: http.client,
        clock: ticker.clock,
        delay: ticker.delay,
      ),
    );
  });

  Future<List<CardSuggestion>> find(
    String query, [
    CardLanguage language = CardLanguage.en,
  ]) => search.search(query, language: language);

  test('AC-2 one row per name, with the newest paper image', () async {
    final eevee = (await find('eev')).single;
    expect(eevee.name, 'Eevee');
    // 6 novembre 2026, le plus petit des deux numéros.
    expect(
      '${eevee.thumbnailUrl}',
      'https://assets.tcgdex.net/en/me/me06/078/low.png',
    );
    // AC-18.
    expect(
      '${eevee.imageUrl}',
      'https://assets.tcgdex.net/en/me/me06/078/high.webp',
    );
  });

  test('AC-2 the thumbnail is the printing the app would print', () async {
    final found = (await find('charizard ex')).single;
    final resolved = await TcgdexSource(gateway: FixtureTcgdex())
        .resolve(const [DeckEntry(qty: 1, name: 'Charizard ex')]);
    expect(found.thumbnailUrl, resolved.resolved.values.single.thumbnailUrl);
  });

  test('AC-2 neither Pocket nor a name without any image', () async {
    expect(await find('x sp'), isEmpty);
    expect(await find('ancient'), isEmpty);
    expect(await find('victini'), isEmpty);
  });

  test('AC-2 accents do not matter, names are in order', () async {
    expect((await find('flabebe')).single.name, 'Flabébé');
    expect(
      [for (final c in await find('char')) c.name],
      ['Charizard', 'Charizard ex'],
    );
  });

  test('AC-6 a French name gives the English line', () async {
    final eevee = (await find('evo', CardLanguage.fr)).single;
    expect((eevee.name, eevee.printedName), ('Eevee', 'Évoli'));
    expect('${eevee.thumbnailUrl}', contains('/fr/'));
    expect((await find('eev', CardLanguage.fr)).single.name, 'Eevee');
  });

  test('a basic energy is known under both its names', () async {
    final energy = (await find('grass')).single;
    expect(energy.name, 'Grass Energy');
    expect(energy.aliases, contains('Basic Grass Energy'));
  });

  test('AC-13 the lists are asked once', () async {
    await search.prepare(language: CardLanguage.fr);
    await find('evo', CardLanguage.fr);
    await find('char', CardLanguage.fr);
    await find('eev');
    expect([for (final r in http.requests) r.url.path]..sort(), [
      '/v2/en/cards',
      '/v2/fr/cards',
      '/v2/graphql',
    ]);
  });

  test('AC-11 a failure is not kept', () async {
    http.down = true;
    await expectLater(find('eev'), throwsA(isA<SourceError>()));
    http.down = false;
    expect(await find('eev'), hasLength(1));
  });
}
