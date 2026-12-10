import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_identifier.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/ports/scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/scryfall_resolver.dart';

import '../../../support/fixtures.dart';

/// Gateway scriptée : enregistre les lots reçus, rend les réponses dans
/// l'ordre (la dernière est répétée).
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

const bolt = DeckEntry(
  qty: 4,
  name: 'Lightning Bolt',
  setCode: '2ed',
  number: '162',
);
const kambal = DeckEntry(qty: 1, name: 'Kambal', setCode: 'otj', number: '211');
const specialist = DeckEntry(
  qty: 1,
  name: 'Slaughter Specialist',
  setCode: 'pmid',
  number: '999zz',
);

void main() {
  late Map<String, Object?> boltCard;
  late Map<String, Object?> kambalCard;

  setUpAll(() {
    // Le lot réel a été demandé avec 2ed/162 et otj/211 : les cartes
    // renvoyées portent donc bien ces set / collector_number.
    final coll = scryfallFixture('collection_with_not_found');
    final data = coll['data'] as List;
    boltCard = (data[0] as Map).cast<String, Object?>();
    kambalCard = (data[1] as Map).cast<String, Object?>();
    expect(boltCard['name'], 'Lightning Bolt');
    expect(boltCard['set'], '2ed');
    expect(kambalCard['name'], 'Kambal, Profiteering Mayor');
  });

  ScryfallResolver resolver(FakeGateway g) =>
      ScryfallResolver(gateway: g, faces: const FaceExtractor());

  test(
    'AC-1 - Duplicates are resolved once and get the canonical name',
    () async {
      final g = FakeGateway([
        CollectionResponse(cards: [boltCard], notFound: const []),
      ]);
      const dup = DeckEntry(
        qty: 1,
        name: 'lightning bolt',
        setCode: '2ed',
        number: '162',
      );

      final result = await resolver(g).resolve([bolt, dup]);

      expect(g.received, [
        [const SetNumberIdentifier(set: '2ed', number: '162')],
      ]);
      final card = result.resolved[const CardKey('2ed-162')]!;
      expect(card.name, 'Lightning Bolt');
      expect(card.faces, hasLength(1));
      expect(result.resolved, hasLength(1));
      expect(result.notFound, isEmpty);
    },
  );

  test(
    'FT-020 AC-5 - resolved cards carry their kind and related parts',
    () async {
      final innkeeper = scryfallFixture('parts_prosperous_innkeeper');
      final g = FakeGateway([
        CollectionResponse(cards: [boltCard, innkeeper], notFound: const []),
      ]);
      const entry = DeckEntry(
        qty: 1,
        name: 'Prosperous Innkeeper',
        setCode: 'afr',
        number: '200',
      );

      final result = await resolver(g).resolve([bolt, entry]);

      final b = result.resolved[const CardKey('2ed-162')]!;
      expect(b.kind, CardKind.card);
      // Bolt cite quatre cartes liées (combo_piece), aucun jeton.
      expect(b.parts, hasLength(4));
      expect(b.parts.any((p) => p.component == 'token'), isFalse);
      final i = result.resolved[const CardKey('afr-200')]!;
      expect(i.kind, CardKind.card);
      expect(i.parts, hasLength(2));
      expect(i.parts.first.name, 'Treasure');
      expect(i.parts.first.component, 'token');
    },
  );

  test(
    'AC-2 - 160 unique cards go out in three batches with progress',
    () async {
      final entries = [
        for (var i = 1; i <= 160; i++)
          DeckEntry(qty: 1, name: 'Card $i', setCode: 'tst', number: '$i'),
      ];
      final g = FakeGateway([
        const CollectionResponse(cards: [], notFound: []),
      ]);
      final progress = <(int, int, int)>[];

      await resolver(g)
          .resolve(entries, onProgress: (u, i, n) => progress.add((u, i, n)));

      expect(g.received.map((b) => b.length), [75, 75, 10]);
      expect(
        g.received.first.first,
        const SetNumberIdentifier(set: 'tst', number: '1'),
      );
      expect(
        g.received.last.last,
        const SetNumberIdentifier(set: 'tst', number: '160'),
      );
      expect(progress, [(160, 1, 3), (160, 2, 3), (160, 3, 3)]);
    },
  );

  test(
    'AC-3 - Not-found in the middle does not shift the following cards',
    () async {
      final g = FakeGateway([
        CollectionResponse(
          cards: [kambalCard, boltCard],
          notFound: const [SetNumberIdentifier(set: 'pmid', number: '999zz')],
        ),
      ]);

      final result = await resolver(g).resolve([kambal, specialist, bolt]);

      expect(result.resolved[const CardKey('2ed-162')]!.name, 'Lightning Bolt');
      expect(
        result.resolved[const CardKey('otj-211')]!.name,
        'Kambal, Profiteering Mayor',
      );
      expect(result.resolved.containsKey(const CardKey('pmid-999zz')), isFalse);
      expect(result.notFound, const [
        NotFoundCard(
          name: 'Slaughter Specialist',
          setCode: 'pmid',
          number: '999zz',
        ),
      ]);
    },
  );

  test('AC-3 - Unmatched response card is ignored, unanswered identifier is not found', () async {
    final g = FakeGateway([
      CollectionResponse(cards: [boltCard], notFound: const []),
    ]);

    final result = await resolver(g).resolve([kambal, specialist]);

    expect(result.resolved, isEmpty);
    expect(result.notFound.map((c) => c.name), [
      'Kambal',
      'Slaughter Specialist',
    ]);
  });

  test('AC-4 - Name identifier matches through a face name', () async {
    final transform = scryfallFixture('transform');
    final g = FakeGateway([
      CollectionResponse(cards: [transform], notFound: const []),
    ]);
    const entry = DeckEntry(qty: 1, name: 'delver of secrets');

    final result = await resolver(g).resolve([entry]);

    expect(
      g.received.single.single,
      const NameIdentifier(name: 'delver of secrets'),
    );
    final card = result.resolved[const CardKey('name-delver of secrets')]!;
    expect(card.name, 'Delver of Secrets // Insectile Aberration');
    expect(card.faces, hasLength(2));
  });

  test('AC-5 - A found card without images counts as not found', () async {
    final imageless = {...boltCard}..remove('image_uris');
    final g = FakeGateway([
      CollectionResponse(cards: [imageless], notFound: const []),
    ]);

    final result = await resolver(g).resolve([bolt]);

    expect(result.resolved, isEmpty);
    expect(result.notFound, const [
      NotFoundCard(name: 'Lightning Bolt', setCode: '2ed', number: '162'),
    ]);
  });

  group('FT-023 AC-2 - Backs of pairs are resolved like cards', () {
    Map<String, Object?> token(String name) {
      for (final c in scryfallFixture('collection_tokens')['data'] as List) {
        final card = (c as Map).cast<String, Object?>();
        if (card['name'] == name) return card;
      }
      throw StateError(name);
    }

    const pair = DeckEntry(
      qty: 2,
      name: 'Treasure',
      setCode: 'tafr',
      number: '15',
      back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
    );

    test('both halves are requested and resolved', () async {
      final g = FakeGateway([
        CollectionResponse(
          cards: [token('Treasure'), token('Soldier')],
          notFound: const [],
        ),
      ]);

      final result = await resolver(g).resolve([pair]);

      expect(g.received.single, const [
        SetNumberIdentifier(set: 'tafr', number: '15'),
        SetNumberIdentifier(set: 'tmkc', number: '3'),
      ]);
      expect(result.resolved.keys, [
        const CardKey('tafr-15'),
        const CardKey('tmkc-3'),
      ]);
      expect(result.resolved[const CardKey('tmkc-3')]!.name, 'Soldier');
      expect(result.notFound, isEmpty);
    });

    test('a missing back is reported, the front still resolves', () async {
      final g = FakeGateway([
        CollectionResponse(cards: [token('Treasure')], notFound: const []),
      ]);

      final result = await resolver(g).resolve([pair]);

      expect(result.resolved.keys, [const CardKey('tafr-15')]);
      expect(result.notFound, const [
        NotFoundCard(name: 'Soldier', setCode: 'tmkc', number: '3'),
      ]);
    });
  });

  test('AC-8 - Gateway errors propagate untouched', () async {
    final g = FakeGateway(
      const [],
      error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
    );

    expect(
      () => resolver(g).resolve([bolt]),
      throwsA(const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30)),
    );
  });

  test('AC-4 (FT-008) - Resolved cards carry their oracle id', () async {
    final g = FakeGateway([
      CollectionResponse(cards: [boltCard], notFound: const []),
    ]);

    final result = await resolver(g).resolve([bolt]);

    expect(
      result.resolved[const CardKey('2ed-162')]!.identity,
      boltCard['oracle_id'],
    );
    expect(boltCard['oracle_id'], isNotNull);
  });

  test('AC-4 (FT-008) - Missing oracle id is null', () async {
    final stripped = {...boltCard}..remove('oracle_id');
    final g = FakeGateway([
      CollectionResponse(cards: [stripped], notFound: const []),
    ]);

    final result = await resolver(g).resolve([bolt]);

    expect(result.resolved[const CardKey('2ed-162')]!.identity, isNull);
  });

  test('AC-6 (FT-010) - Border colour is decoded, defaults to black', () async {
    final g = FakeGateway([
      CollectionResponse(cards: [boltCard, kambalCard], notFound: const []),
    ]);

    final result = await resolver(g).resolve([bolt, kambal]);

    // 2ED (Unlimited) est à bordure blanche dans la fixture réelle.
    expect(boltCard['border_color'], 'white');
    expect(
      result.resolved[const CardKey('2ed-162')]!.borderColor,
      BorderColor.white,
    );
    expect(
      result.resolved[const CardKey('otj-211')]!.borderColor,
      BorderColor.black,
    );

    final stripped = {...boltCard}..remove('border_color');
    final g2 = FakeGateway([
      CollectionResponse(cards: [stripped], notFound: const []),
    ]);
    final r2 = await resolver(g2).resolve([bolt]);
    expect(
      r2.resolved[const CardKey('2ed-162')]!.borderColor,
      BorderColor.black,
    );
  });

  test('FT-009 - Resolved cards carry a normal-size thumbnail (root or first face)', () async {
    final transform = scryfallFixture('transform');
    final g = FakeGateway([
      CollectionResponse(cards: [boltCard, transform], notFound: const []),
    ]);
    const delver = DeckEntry(qty: 1, name: 'delver of secrets');

    final result = await resolver(g).resolve([bolt, delver]);

    expect(
      result.resolved[const CardKey('2ed-162')]!.thumbnailUrl.toString(),
      ((boltCard['image_uris'] as Map)['normal']),
    );
    expect(
      result.resolved[const CardKey('name-delver of secrets')]!.thumbnailUrl
          .toString(),
      (((transform['card_faces'] as List)[0] as Map)['image_uris']
          as Map)['normal'],
    );
  });
}
