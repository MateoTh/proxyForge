import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';

import '../../../support/fixtures.dart';

Uri _rootPng(Map<String, Object?> card) =>
    Uri.parse((card['image_uris'] as Map)['png'] as String);

Uri _facePng(Map<String, Object?> card, int index) => Uri.parse(
  ((card['card_faces'] as List)[index] as Map)['image_uris']['png'] as String,
);

void main() {
  const extractor = FaceExtractor();

  group('FaceExtractor', () {
    test('AC-6 - Transform card yields front then back', () {
      final card = scryfallFixture('transform');
      expect(card['layout'], 'transform');

      final faces = extractor.extract(card);

      expect(faces, [
        CardFace(side: FaceSide.front, imageUrl: _facePng(card, 0)),
        CardFace(side: FaceSide.back, imageUrl: _facePng(card, 1)),
      ]);
    });

    test('AC-6 - Modal DFC, double-faced token and reversible card behave the same', () {
      for (final name in [
        'modal_dfc',
        'double_faced_token',
        'reversible_card',
      ]) {
        final card = scryfallFixture(name);
        expect(card['layout'], name, reason: 'fixture $name');

        final faces = extractor.extract(card);

        expect(faces.map((f) => f.side), [
          FaceSide.front,
          FaceSide.back,
        ], reason: 'fixture $name');
        expect(faces[0].imageUrl, _facePng(card, 0), reason: 'fixture $name');
        expect(faces[1].imageUrl, _facePng(card, 1), reason: 'fixture $name');
      }
    });

    test('AC-7 - Split, adventure, flip, aftermath yield one root face '
        'despite card_faces', () {
      for (final name in ['split', 'adventure', 'flip', 'aftermath']) {
        final card = scryfallFixture(name);
        expect(
          card['card_faces'],
          isA<List>(),
          reason: 'fixture $name must carry card_faces',
        );

        final faces = extractor.extract(card);

        expect(faces, [
          CardFace(side: FaceSide.front, imageUrl: _rootPng(card)),
        ], reason: 'fixture $name');
      }
    });

    test('AC-7 - Meld and normal yield one root face', () {
      for (final name in ['meld', 'normal']) {
        final card = scryfallFixture(name);

        final faces = extractor.extract(card);

        expect(faces, [
          CardFace(side: FaceSide.front, imageUrl: _rootPng(card)),
        ], reason: 'fixture $name');
      }
    });

    test('AC-7 - Unknown or missing layout falls back to one root face', () {
      final base = scryfallFixture('normal');
      final unknown = {...base, 'layout': 'some_future_layout'};
      final missing = {...base}..remove('layout');

      for (final card in [unknown, missing]) {
        expect(extractor.extract(card), [
          CardFace(side: FaceSide.front, imageUrl: _rootPng(base)),
        ]);
      }
    });

    test('AC-8 - png preferred, large as fallback', () {
      final base = scryfallFixture('normal');
      final largeOnly = {
        ...base,
        'image_uris': {'large': 'https://cards.example/large.jpg'},
      };

      final faces = extractor.extract(largeOnly);

      expect(
        faces.single.imageUrl,
        Uri.parse('https://cards.example/large.jpg'),
      );
    });

    test('AC-8 - No image at all yields an empty list', () {
      final base = scryfallFixture('normal');
      final noImage = {...base}..remove('image_uris');

      expect(extractor.extract(noImage), isEmpty);
    });

    test('AC-8 - Two-sided card with one imageless face keeps only the face '
        'that has an image', () {
      final base = scryfallFixture('transform');
      final faces = List<Object?>.from(base['card_faces'] as List);
      faces[1] = {...(faces[1] as Map<String, Object?>)}..remove('image_uris');
      final card = {...base, 'card_faces': faces};

      final result = extractor.extract(card);

      expect(result, [
        CardFace(side: FaceSide.front, imageUrl: _facePng(base, 0)),
      ]);
    });
  });
}
