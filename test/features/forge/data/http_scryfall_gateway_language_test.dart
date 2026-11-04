import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/scryfall_card_mapper.dart';

import '../../../support/ticker.dart';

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
    expect(Printing.fromJson(jsonDecodeMap(body))!.lowRes, isTrue);
  });
}
