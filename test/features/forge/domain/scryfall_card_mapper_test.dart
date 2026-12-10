import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_identifier.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_card_mapper.dart';

import '../../../support/fixtures.dart';

/// Objet jeton de `collection_tokens.json` par nom (et extension).
Map<String, Object?> tokenObject(String name, {String? set}) {
  final data = scryfallFixture('collection_tokens')['data'] as List;
  for (final c in data) {
    final card = (c as Map).cast<String, Object?>();
    if (card['name'] == name && (set == null || card['set'] == set)) {
      return card;
    }
  }
  throw StateError('Pas de jeton $name dans la fixture');
}

void main() {
  group('FT-064 AC-1 backThumbnailOf', () {
    test('a modal DFC exposes the normal image of its second face', () {
      final mdfc = scryfallFixture('modal_dfc');
      expect(
        ScryfallCardMapper.backThumbnailOf(mdfc).toString(),
        'https://cards.scryfall.io/normal/back/2/2/'
        '228e551e-023a-4c9a-8f32-58dae6ffdf7f.jpg?1783929350',
      );
      final card = ScryfallCardMapper.toResolved(
        mdfc,
        key: const CardKey('x-1'),
        faces: const FaceExtractor(),
      )!;
      expect(card.backThumbnailUrl, ScryfallCardMapper.backThumbnailOf(mdfc));
    });

    test('single-image cards have no back thumbnail', () {
      expect(
        ScryfallCardMapper.backThumbnailOf(scryfallFixture('normal')),
        isNull,
      );
      expect(
        ScryfallCardMapper.backThumbnailOf({
          'image_uris': {'normal': 'https://c/root.jpg'},
          'card_faces': [
            {'name': 'A'},
            {'name': 'B'},
          ],
        }),
        isNull,
        reason: 'image à la racine : une seule image (flip, adventure)',
      );
      expect(
        ScryfallCardMapper.backThumbnailOf({
          'card_faces': [
            {
              'image_uris': {'normal': 'https://c/a.jpg'},
            },
            {'name': 'B'},
          ],
        }),
        isNull,
        reason: '2ᵉ face sans image',
      );
    });
  });

  group('FT-020 AC-1 kindOf', () {
    test('a regular card is a card', () {
      expect(
        ScryfallCardMapper.kindOf(scryfallFixture('normal')),
        CardKind.card,
      );
      expect(
        ScryfallCardMapper.kindOf(scryfallFixture('transform')),
        CardKind.card,
      );
    });

    test('token set objects are classified by type line', () {
      expect(
        ScryfallCardMapper.kindOf(tokenObject('Treasure', set: 'tafr')),
        CardKind.token,
      );
      expect(ScryfallCardMapper.kindOf(tokenObject('Soldier')), CardKind.token);
      expect(
        ScryfallCardMapper.kindOf(
          tokenObject("Elspeth, Sun's Champion Emblem"),
        ),
        CardKind.emblem,
      );
      expect(
        ScryfallCardMapper.kindOf(tokenObject('Dungeon of the Mad Mage')),
        CardKind.dungeon,
        reason: 'layout normal, set_type token, type_line Dungeon',
      );
      expect(
        ScryfallCardMapper.kindOf(
          tokenObject('The Ring // The Ring Tempts You'),
        ),
        CardKind.emblem,
        reason: 'Emblem // Card',
      );
      expect(
        ScryfallCardMapper.kindOf(tokenObject('Innistrad Checklist')),
        CardKind.helper,
      );
    });

    test('a double-faced token outside a token set is still a token', () {
      final human = scryfallFixture('double_faced_token');
      expect(human['set_type'], 'promo');
      expect(ScryfallCardMapper.kindOf(human), CardKind.token);
    });

    test('isExtra is everything but a card', () {
      expect(CardKind.card.isExtra, isFalse);
      for (final k in CardKind.values.where((k) => k != CardKind.card)) {
        expect(k.isExtra, isTrue, reason: '$k');
      }
    });
  });

  group('FT-020 AC-1 partsOf', () {
    test('Prosperous Innkeeper lists its Treasure and itself', () {
      final parts = ScryfallCardMapper.partsOf(
        scryfallFixture('parts_prosperous_innkeeper'),
      );
      expect(parts, hasLength(2));
      expect(
        parts.first,
        const RelatedPart(
          id: 'a3a684b7-27e0-4d9e-a064-9e03c6e50c89',
          name: 'Treasure',
          typeLine: 'Token Artifact — Treasure',
          component: 'token',
        ),
      );
      expect(parts.last.component, 'combo_piece');
      expect(parts.last.name, 'Prosperous Innkeeper');
    });

    test('no all_parts gives no parts; malformed elements are skipped', () {
      expect(ScryfallCardMapper.partsOf({'name': 'X'}), isEmpty);
      expect(ScryfallCardMapper.partsOf({'all_parts': 'nope'}), isEmpty);
      final parts = ScryfallCardMapper.partsOf({
        'all_parts': [
          {'component': 'token', 'name': 'Sans id'},
          {'id': 'x', 'component': 'token'},
          {'id': 'y', 'component': 'token', 'name': 'Ok'},
          'string',
        ],
      });
      expect(parts, [
        const RelatedPart(
          id: 'y',
          name: 'Ok',
          typeLine: '',
          component: 'token',
        ),
      ]);
    });
  });

  group('FT-020 AC-1 toResolved', () {
    test('maps a token object to a resolved card with its kind', () {
      final card = ScryfallCardMapper.toResolved(
        tokenObject('Treasure', set: 'tafr'),
        key: const CardKey('tafr-15'),
        faces: const FaceExtractor(),
      )!;
      expect(card.key, const CardKey('tafr-15'));
      expect(card.name, 'Treasure');
      expect(card.kind, CardKind.token);
      expect(card.set, 'tafr');
      expect(card.number, '15');
      expect(card.identity, '3c549374-6c37-42e0-8d88-a8555d46732d');
      expect(card.thumbnailUrl, isNotNull);
      expect(card.faces, hasLength(1));
      expect(card.borderColor, BorderColor.black);
      expect(card.parts, isEmpty);
    });

    test('The Ring keeps both faces and the first-face thumbnail', () {
      final card = ScryfallCardMapper.toResolved(
        tokenObject('The Ring // The Ring Tempts You'),
        key: const CardKey('tltr-H13'),
        faces: const FaceExtractor(),
      )!;
      expect(card.faces, hasLength(2));
      expect(card.thumbnailUrl, isNotNull);
      expect(card.kind, CardKind.emblem);
    });

    test('an object without image is null; fallback name applies', () {
      expect(
        ScryfallCardMapper.toResolved(
          {'name': 'Ghost'},
          key: const CardKey('x-1'),
          faces: const FaceExtractor(),
        ),
        isNull,
      );
      final card = ScryfallCardMapper.toResolved(
        {
          'image_uris': {'png': 'https://img/x.png'},
        },
        key: const CardKey('x-1'),
        faces: const FaceExtractor(),
        fallbackName: 'Écrit ainsi',
      )!;
      expect(card.name, 'Écrit ainsi');
      expect(card.kind, CardKind.card);
    });
  });

  group('FT-020 AC-3 matches', () {
    final card = <String, Object?>{
      'id': 'abc',
      'name': 'Fire // Ice',
      'set': 'apc',
      'collector_number': '128',
      'card_faces': [
        {'name': 'Fire'},
        {'name': 'Ice'},
      ],
    };

    test('by id, set + number, name or face name', () {
      expect(
        ScryfallCardMapper.matches(const IdIdentifier('abc'), card),
        isTrue,
      );
      expect(
        ScryfallCardMapper.matches(const IdIdentifier('zzz'), card),
        isFalse,
      );
      expect(
        ScryfallCardMapper.matches(
          const SetNumberIdentifier(set: 'apc', number: '128'),
          card,
        ),
        isTrue,
      );
      expect(
        ScryfallCardMapper.matches(const NameIdentifier(name: 'ice'), card),
        isTrue,
      );
      expect(
        ScryfallCardMapper.matches(
          const NameIdentifier(name: 'Fire // Ice'),
          card,
        ),
        isTrue,
      );
      expect(
        ScryfallCardMapper.matches(
          const NameIdentifier(name: 'fire//ice'),
          card,
        ),
        isTrue,
      );
      expect(
        ScryfallCardMapper.matches(const NameIdentifier(name: 'Water'), card),
        isFalse,
      );
    });
  });
}
