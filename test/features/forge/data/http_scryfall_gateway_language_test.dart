import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_card_mapper.dart';

import '../../../support/ticker.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

/// FT-079 AC-3 : `/cards/{set}/{num}/{lang}` (fixture réelle du 2026-11-04).
Map<String, Object?> jsonDecodeMap(String s) =>
    (jsonDecode(s) as Map).cast<String, Object?>();

void main() {
  late Ticker ticker;

  setUp(() => ticker = Ticker(DateTime(2026, 11, 4, 12)));

  HttpScryfallGateway gateway(http.Client client) => HttpScryfallGateway(
    client: client,
    clock: ticker.clock,
    delay: ticker.delay,
  );

  final body = File('test/fixtures/scryfall/otj_211_fr.json')
      .readAsStringSync();

  test('a localized print is fetched by set, number and language', () async {
    late Uri asked;
    final g = gateway(
      MockClient((r) async {
        asked = r.url;
        return http.Response(
          body,
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    final json = await g.localized('otj', '211', 'fr');
    expect(asked.toString(), 'https://api.scryfall.com/cards/otj/211/fr');
    expect(json!['printed_name'], 'Kambal, maire profiteur');
  });

  test('a 404 means the print does not exist in that language', () async {
    final g = gateway(
      MockClient(
        (_) async => http.Response(
          '{"object":"error","code":"not_found","status":404}',
          404,
        ),
      ),
    );
    expect(await g.localized('pmid', '122p', 'fr'), isNull);
  });

  test('the mapper reads lang, printed name and low resolution', () {
    final card = ScryfallCardMapper.toResolved(
      jsonDecodeMap(body),
      key: const CardKey('otj-211~fr'),
      faces: const FaceExtractor(),
    )!;
    expect(card.name, 'Kambal, Profiteering Mayor');
    expect(card.lang, 'fr');
    expect(card.printedName, 'Kambal, maire profiteur');
    expect(card.lowRes, isTrue);
    expect(ScryfallPrinting.fromJson(jsonDecodeMap(body))!.lowRes, isTrue);
  });

  group(
    'FT-080 AC-1 — langues d\'une impression, impressions d\'une langue',
    () {
      http.Response ok(String file) => http.Response(
        File('test/fixtures/scryfall/$file').readAsStringSync(),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );

      test('the languages of one print come from a lang:any search', () async {
        late Uri asked;
        final g = gateway(
          MockClient((r) async {
            asked = r.url;
            return ok('languages_moc_211.json');
          }),
        );
        final langs = await g.printLanguages('moc', '211');
        expect(asked.path, '/cards/search');
        expect(asked.queryParameters, {
          'q': 'set:moc cn:211 lang:any',
          'unique': 'prints',
          'include_multilingual': 'true',
        });
        expect(langs.map((p) => p.lang), [
          'en',
          'de',
          'es',
          'fr',
          'it',
          'ja',
          'pt',
          'zhs',
        ]);
        expect(langs.where((p) => p.lowRes).map((p) => p.lang), [
          'de',
          'es',
          'fr',
          'it',
          'ja',
          'pt',
          'zhs',
        ]);
      });

      test('cn: is not exact on Scryfall: other numbers are dropped', () async {
        final g = gateway(
          MockClient((_) async => ok('languages_pmid_122p.json')),
        );
        final langs = await g.printLanguages('pmid', '122p');
        expect(langs.map((p) => (p.number, p.lang)), [('122p', 'en')]);
      });

      test('the prints of a card in one language, newest first', () async {
        late Uri asked;
        final g = gateway(
          MockClient((r) async {
            asked = r.url;
            return ok('printings_swords_fr.json');
          }),
        );
        final prints = await g.printingsIn('ORACLE', CardLanguage.fr);
        expect(asked.queryParameters, {
          'q': 'oracleid:ORACLE lang:fr',
          'unique': 'prints',
          'order': 'released',
          'dir': 'desc',
        });
        expect(prints.first.key, const CardKey('trc-429'));
        expect(prints.every((p) => p.lang == 'fr'), isTrue);
        final byKey = {for (final p in prints) p.key.value: p};
        expect(byKey['frc-37']!.lowRes, isFalse);
        expect(byKey['moc-211']!.lowRes, isTrue);
        expect(byKey['moc-211']!.printedName, 'Retour au pays');
      });

      test('no match is an empty list, for both searches', () async {
        final g = gateway(
          MockClient(
            (_) async => http.Response(
              '{"object":"error","code":"not_found","status":404}',
              404,
            ),
          ),
        );
        expect(await g.printLanguages('sld', '2167'), isEmpty);
        expect(await g.printingsIn('ORACLE', CardLanguage.ko), isEmpty);
      });
    },
  );
}
