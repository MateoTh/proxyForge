import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/card_details.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_card_mapper.dart';

import '../../../support/fixtures.dart';

import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

/// FT-084 AC-1 : image grande, noms et artistes de face, édition, année,
/// cadre — lus sur l'objet Scryfall pour la carte résolue et l'impression.

const _png =
    'https://cards.scryfall.io/png/front/2/2/'
    '228e551e-023a-4c9a-8f32-58dae6ffdf7f.png?1783929350';
const _pngBack =
    'https://cards.scryfall.io/png/back/2/2/'
    '228e551e-023a-4c9a-8f32-58dae6ffdf7f.png?1783929350';

CardDetails _details(String fixture) =>
    ScryfallCardMapper.detailsOf(scryfallFixture(fixture));

void main() {
  group('FT-084 AC-1 — FaceExtractor.isTwoSided', () {
    test('two images for transform, modal_dfc, reversible_card', () {
      for (final f in ['transform', 'modal_dfc', 'reversible_card']) {
        expect(FaceExtractor.isTwoSided(scryfallFixture(f)), isTrue, reason: f);
      }
    });

    test('one image for normal, split, adventure, flip, meld, aftermath', () {
      for (final f in [
        'normal',
        'split',
        'adventure',
        'flip',
        'meld',
        'aftermath',
      ]) {
        expect(
          FaceExtractor.isTwoSided(scryfallFixture(f)),
          isFalse,
          reason: f,
        );
      }
    });
  });

  group('FT-084 AC-1 — détails d\'une carte simple', () {
    test('set name, release year, artist, no frame label data', () {
      final d = _details('normal');
      expect(d.setName, 'Marvel Super Heroes Commander');
      expect(d.releaseYear, 2026);
      expect(d.artistOf(FaceSide.front), 'Milivoj Ćeran');
      expect(d.titleOf(FaceSide.front, fallback: '?'), 'Lightning Bolt');
      expect(d.frameEffects, isEmpty);
      expect(d.promo, isFalse);
    });

    test('the resolved card carries the details and the png face', () {
      final json = scryfallFixture('normal');
      final card = ScryfallCardMapper.toResolved(
        json,
        key: const CardKey('x-1'),
        faces: const FaceExtractor(),
      )!;
      expect(card.details, ScryfallCardMapper.detailsOf(json));
      expect(
        card.faces.single.imageUrl.toString(),
        'https://cards.scryfall.io/png/front/7/6/'
        '7673784e-db4b-43a1-8d55-1bb9fc1e284f.png?1783903008',
      );
    });
  });

  group('FT-084 AC-1 — double face', () {
    test('face names and artists are read per face', () {
      final d = _details('modal_dfc');
      expect(d.titleOf(FaceSide.front, fallback: '?'), 'Valakut Awakening');
      expect(d.titleOf(FaceSide.back, fallback: '?'), 'Valakut Stoneforge');
      expect(d.artistOf(FaceSide.back), 'Campbell White');
      expect(d.setName, 'Zendikar Rising');
      expect(d.releaseYear, 2020);
    });

    test('a transform card (battle shape) names both faces', () {
      final d = _details('transform');
      expect(d.titleOf(FaceSide.front, fallback: '?'), 'Delver of Secrets');
      expect(d.titleOf(FaceSide.back, fallback: '?'), 'Insectile Aberration');
    });

    test('the printing carries both png faces and the details', () {
      final json = scryfallFixture('modal_dfc');
      final p = ScryfallPrinting.fromJson(json)!;
      expect(p.faces.map((f) => f.imageUrl.toString()), [_png, _pngBack]);
      expect(p.faces.map((f) => f.side), [FaceSide.front, FaceSide.back]);
      expect(p.details, ScryfallCardMapper.detailsOf(json));
    });

    test('a reversible card has two faces without a root oracle id', () {
      final json = scryfallFixture('reversible_card');
      final p = ScryfallPrinting.fromJson(json)!;
      expect(p.faces, hasLength(2));
      final d = ScryfallCardMapper.detailsOf(json);
      expect(d.frameEffects, contains('inverted'));
      expect(
        d.titleOf(FaceSide.back, fallback: '?'),
        'Zndrsplt, Eye of Wisdom',
      );
    });
  });

  group('FT-084 AC-1 — une image, nom entier', () {
    test('a split card keeps its full name and its root artist', () {
      final d = _details('split');
      expect(d.titleOf(FaceSide.front, fallback: '?'), 'Fire // Ice');
      expect(d.artistOf(FaceSide.front), 'David Martin & Franz Vohwinkel');
      final p = ScryfallPrinting.fromJson(scryfallFixture('split'))!;
      expect(p.faces, hasLength(1));
    });

    test('an adventure keeps its full name', () {
      final d = _details('adventure');
      expect(
        d.titleOf(FaceSide.front, fallback: '?'),
        'Bonecrusher Giant // Stomp',
      );
    });
  });

  group('FT-084 AC-1 — champs absents', () {
    final bare = <String, Object?>{
      'object': 'card',
      'name': 'Bare',
      'set': 'tst',
      'collector_number': '1',
      'layout': 'normal',
      'image_uris': {
        'normal': 'https://c/normal/tst-1.jpg',
        'large': 'https://c/large/tst-1.jpg',
      },
    };

    test('no artist, no release date: unknown, not 1993', () {
      final d = ScryfallCardMapper.detailsOf(bare);
      expect(d.artistOf(FaceSide.front), isNull);
      expect(d.releaseYear, isNull);
      expect(d.setName, isNull);
      expect(ScryfallPrinting.fromJson(bare)!.details.releaseYear, isNull);
    });

    test('without png the large image falls back to large', () {
      final p = ScryfallPrinting.fromJson(bare)!;
      expect(p.faces.single.imageUrl.toString(), 'https://c/large/tst-1.jpg');
    });

    test('no face name: the title falls back', () {
      const d = CardDetails();
      expect(d.titleOf(FaceSide.back, fallback: 'Kambal'), 'Kambal');
    });

    test('promo and frame effects are read', () {
      final d = ScryfallCardMapper.detailsOf({
        ...bare,
        'promo': true,
        'frame_effects': ['extendedart'],
      });
      expect(d.promo, isTrue);
      expect(d.frameEffects, ['extendedart']);
    });
  });

  group('FT-084 AC-1 — Printing.sharpened garde les détails', () {
    test('sharpened keeps faces and details', () {
      final p = ScryfallPrinting.fromJson(scryfallFixture('modal_dfc'))!;
      final s = p.sharpened();
      expect(s.faces, p.faces);
      expect(s.details, p.details);
    });
  });
}
