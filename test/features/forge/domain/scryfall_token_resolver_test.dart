import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/card_identifier.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/ports/scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/scryfall_token_resolver.dart';

import '../../../support/fixtures.dart';

class FakeGateway implements ScryfallGateway {
  FakeGateway(this.responses, {this.error});

  final List<CollectionResponse> responses;
  final Object? error;
  final List<List<CardIdentifier>> received = [];

  @override
  Future<CollectionResponse> collection(
    List<CardIdentifier> identifiers,
  ) async {
    received.add(List.of(identifiers));
    if (error != null) throw error!;
    return responses[(received.length - 1).clamp(0, responses.length - 1)];
  }
}

const treasureOracle = '3c549374-6c37-42e0-8d88-a8555d46732d';

void main() {
  late List<Map<String, Object?>> tokens;
  late List<RelatedPart> parts;

  setUpAll(() {
    tokens = [
      for (final c in scryfallFixture('collection_tokens')['data'] as List)
        (c as Map).cast<String, Object?>(),
    ];
    expect(tokens, hasLength(7));
    // Les parties telles qu'`all_parts` les cite : id, nom, type, composant.
    parts = [
      for (final t in tokens)
        RelatedPart(
          id: t['id'] as String,
          name: t['name'] as String,
          typeLine: t['type_line'] as String,
          component: t['layout'] == 'token' ? 'token' : 'combo_piece',
        ),
    ];
  });

  ScryfallTokenResolver resolver(FakeGateway g) =>
      ScryfallTokenResolver(gateway: g, faces: const FaceExtractor());

  CollectionResponse all() => CollectionResponse(cards: tokens, notFound: []);

  test(
    'FT-020 AC-4 - seven parts, one call, six cards (Treasure once)',
    () async {
      final g = FakeGateway([all()]);

      final cards = await resolver(g).resolve(parts);

      expect(g.received, hasLength(1));
      expect(g.received.single, [for (final p in parts) IdIdentifier(p.id)]);
      expect(cards.map((c) => c.key.value).toList(), [
        'tafr-15',
        'tmkc-3',
        'tcmm-80',
        'tafr-20',
        'tltr-H13',
        'tisd-13',
      ]);
      expect(cards.map((c) => c.kind).toList(), [
        CardKind.token,
        CardKind.token,
        CardKind.emblem,
        CardKind.dungeon,
        CardKind.emblem,
        CardKind.helper,
      ]);
      final treasure = cards.first;
      expect(treasure.name, 'Treasure');
      expect(treasure.oracleId, treasureOracle);
      expect(treasure.set, 'tafr');
      expect(treasure.number, '15');
      expect(treasure.thumbnailUrl, isNotNull);
      expect(cards[4].faces, hasLength(2), reason: 'The Ring est double face');
    },
  );

  test('FT-020 AC-4 - already resolved oracle ids are not proposed', () async {
    final g = FakeGateway([all()]);

    final cards = await resolver(g)
        .resolve(parts, excludeOracleIds: {treasureOracle});

    expect(cards, hasLength(5));
    expect(cards.map((c) => c.name), isNot(contains('Treasure')));
  });

  test('FT-020 AC-4 - a part missing from data is silently dropped', () async {
    final g = FakeGateway([
      CollectionResponse(
        cards: tokens.where((t) => t['name'] != 'Soldier').toList(),
        notFound: [IdIdentifier(parts[2].id)],
      ),
    ]);

    final cards = await resolver(g).resolve(parts);

    expect(cards.map((c) => c.name), isNot(contains('Soldier')));
    expect(cards, hasLength(5));
  });

  test('FT-020 AC-4 - 80 parts go out in two batches', () async {
    final g = FakeGateway([const CollectionResponse(cards: [], notFound: [])]);
    final many = [
      for (var i = 0; i < 80; i++)
        RelatedPart(id: 'id-$i', name: 'T$i', typeLine: '', component: 'token'),
    ];

    final cards = await resolver(g).resolve(many);

    expect(g.received.map((b) => b.length), [75, 5]);
    expect(g.received.first.first, const IdIdentifier('id-0'));
    expect(g.received.last.last, const IdIdentifier('id-79'));
    expect(cards, isEmpty);
  });

  test('FT-020 AC-4 - gateway errors propagate', () async {
    final g = FakeGateway(
      const [],
      error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
    );
    await expectLater(
      resolver(g).resolve(parts),
      throwsA(isA<ScryfallNetworkError>()),
    );
  });

  test('FT-020 AC-4 - no parts, no call', () async {
    final g = FakeGateway([all()]);
    expect(await resolver(g).resolve(const []), isEmpty);
    expect(g.received, isEmpty);
  });
}
