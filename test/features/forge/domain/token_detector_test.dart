import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_card_mapper.dart';
import 'package:proxyforge/features/forge/domain/token_detector.dart';

import '../../../support/fixtures.dart';

ResolvedCard resolvedFixture(String name) {
  final json = scryfallFixture(name);
  return ScryfallCardMapper.toResolved(
    json,
    key: CardKey('${json['set']}-${json['collector_number']}'),
    faces: const FaceExtractor(),
  )!;
}

const treasure = RelatedPart(
  id: 'a3a684b7-27e0-4d9e-a064-9e03c6e50c89',
  name: 'Treasure',
  typeLine: 'Token Artifact — Treasure',
  component: 'token',
);

void main() {
  const detector = TokenDetector();

  test('FT-020 AC-2 - tokens, emblems and dungeons once each, in order', () {
    final resolved = [
      resolvedFixture('parts_prosperous_innkeeper'),
      resolvedFixture('parts_raise_the_alarm'),
      resolvedFixture('parts_elspeth_suns_champion'),
      resolvedFixture('parts_cloister_gargoyle'),
      resolvedFixture('parts_frodo_saurons_bane'),
      resolvedFixture('parts_delver_of_secrets'),
    ];

    final parts = detector.detect(resolved);

    expect(parts.map((p) => p.name).toList(), [
      'Treasure',
      'Soldier',
      "Elspeth, Sun's Champion Emblem",
      'Soldier',
      'Dungeon of the Mad Mage',
      'Lost Mine of Phandelver',
      'Tomb of Annihilation',
      'The Ring // The Ring Tempts You',
    ]);
    expect(parts.map((p) => p.id).toList(), [
      'a3a684b7-27e0-4d9e-a064-9e03c6e50c89',
      '23b4c4d7-5b53-417a-a61b-df56eec4a274',
      'dffbc23b-23d3-4cc5-9ea2-fa3aab785ffe',
      '3a14b1a7-812b-49d5-80ff-47b7ffdb4678',
      '6f509dbe-6ec7-4438-ab36-e20be46c9922',
      '59b11ff8-f118-4978-87dd-509dc0c8c932',
      '70b284bd-7a8f-4b60-8238-f746bdc5b236',
      '7215460e-8c06-47d0-94e5-d1832d0218af',
    ]);
    final names = parts.map((p) => p.name);
    expect(names, isNot(contains('Innistrad Checklist')));
    expect(names, isNot(contains('A-Cloister Gargoyle')));
    expect(names, isNot(contains('Cloister Gargoyle')));
    expect(names, isNot(contains('Prosperous Innkeeper')));
    expect(names, isNot(contains("Elspeth, Sun's Champion")));
  });

  test('FT-020 AC-2 - the same part cited by two cards is proposed once', () {
    final dockside = ResolvedCard(
      key: CardKey('2x2-107'),
      name: 'Dockside Extortionist',
      faces: [CardFace(side: FaceSide.front, imageUrl: _url)],
      parts: const [treasure],
    );
    final parts = detector.detect([
      resolvedFixture('parts_prosperous_innkeeper'),
      dockside,
    ]);
    expect(parts, [treasure]);
  });

  test('FT-023 AC-8 - creators maps a token name to the cards citing it', () {
    final dockside = ResolvedCard(
      key: const CardKey('2x2-107'),
      name: 'Dockside Extortionist',
      faces: [CardFace(side: FaceSide.front, imageUrl: _url)],
      parts: const [treasure],
    );
    final creators = detector.creators([
      resolvedFixture('parts_prosperous_innkeeper'),
      dockside,
      resolvedFixture('parts_delver_of_secrets'),
    ]);

    expect(creators['Treasure'], {
      const CardKey('afr-200'),
      const CardKey('2x2-107'),
    });
    expect(creators.containsKey('Innistrad Checklist'), isFalse);
    expect(creators.containsKey('Prosperous Innkeeper'), isFalse);
  });

  test('FT-020 AC-2 - meld parts and cards without parts give nothing', () {
    final meldy = ResolvedCard(
      key: CardKey('emn-130a'),
      name: 'Hanweir Garrison',
      faces: [CardFace(side: FaceSide.front, imageUrl: _url)],
      parts: const [
        RelatedPart(
          id: 'm1',
          name: 'Hanweir, the Writhing Township',
          typeLine: 'Legendary Creature — Eldrazi Ooze',
          component: 'meld_result',
        ),
        RelatedPart(
          id: 'm2',
          name: 'Hanweir Battlements',
          typeLine: 'Land',
          component: 'meld_part',
        ),
      ],
    );
    expect(detector.detect([meldy, resolvedFixture('normal')]), isEmpty);
    expect(detector.detect(const []), isEmpty);
  });
}

final _url = Uri.parse('https://img/x.png');
