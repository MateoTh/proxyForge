import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/face_extractor.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/illustration_box.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/scryfall_card_mapper.dart';

import '../../../support/fixtures.dart';

Map<String, Object?> card({
  String? frame = '2015',
  String layout = 'normal',
  bool fullArt = false,
  String border = 'black',
  List<String>? effects,
  String typeLine = 'Instant',
  List<Map<String, Object?>>? faces,
}) => {
  'frame': ?frame,
  'layout': layout,
  'full_art': fullArt,
  'border_color': border,
  'frame_effects': ?effects,
  'type_line': typeLine,
  'card_faces': ?faces,
};

void main() {
  group('FT-063 AC-1 IllustrationBox.detect', () {
    test('The three measured frames have their box', () {
      expect(
        IllustrationBox.detect(card()),
        const IllustrationBox(
          frame: '2015',
          x: 0.0767,
          y: 0.1129,
          width: 0.8476,
          height: 0.4429,
        ),
      );
      expect(
        IllustrationBox.detect(card(frame: '2003')),
        const IllustrationBox(
          frame: '2003',
          x: 0.088,
          y: 0.115,
          width: 0.826,
          height: 0.441,
        ),
      );
      expect(
        IllustrationBox.detect(card(frame: '1993')),
        const IllustrationBox(
          frame: '1993',
          x: 0.127,
          y: 0.100,
          width: 0.758,
          height: 0.441,
        ),
      );
    });

    test('Frames not measured are not recognised', () {
      for (final f in ['1997', 'future', null, 'x']) {
        expect(IllustrationBox.detect(card(frame: f)), isNull, reason: f);
      }
    });

    test('Art outside the box is not recognised', () {
      expect(IllustrationBox.detect(card(fullArt: true)), isNull);
      expect(IllustrationBox.detect(card(border: 'borderless')), isNull);
      for (final e in [
        'extendedart',
        'showcase',
        'inverted',
        'etched',
        'fullart',
      ]) {
        expect(
          IllustrationBox.detect(card(effects: ['legendary', e])),
          isNull,
          reason: e,
        );
      }
    });

    test('Harmless frame effects keep the box', () {
      for (final e in ['legendary', 'snow', 'nyxtouched', 'sunmoondfc']) {
        expect(
          IllustrationBox.detect(card(effects: [e])),
          isNotNull,
          reason: e,
        );
      }
    });

    test('Only normal, transform and modal DFC layouts are recognised', () {
      for (final l in ['normal', 'transform', 'modal_dfc']) {
        expect(IllustrationBox.detect(card(layout: l)), isNotNull, reason: l);
      }
      for (final l in [
        'split',
        'flip',
        'adventure',
        'saga',
        'class',
        'leveler',
        'meld',
        'token',
        'double_faced_token',
        'emblem',
        'art_series',
      ]) {
        expect(IllustrationBox.detect(card(layout: l)), isNull, reason: l);
      }
    });

    test('Planeswalkers and battles are not recognised, on any face', () {
      expect(
        IllustrationBox.detect(card(typeLine: 'Legendary Planeswalker — Jace')),
        isNull,
      );
      expect(
        IllustrationBox.detect(
          card(
            layout: 'transform',
            typeLine: 'Legendary Creature — Human // Legendary Planeswalker',
            faces: [
              {'type_line': 'Legendary Creature — Human'},
              {'type_line': 'Legendary Planeswalker — Liliana'},
            ],
          ),
        ),
        isNull,
      );
      expect(
        IllustrationBox.detect(
          card(layout: 'transform', typeLine: 'Battle — Siege // Creature'),
        ),
        isNull,
      );
    });

    test('Resolved cards and printings carry it (fixtures)', () {
      for (final f in ['normal', 'transform', 'modal_dfc']) {
        final json = scryfallFixture(f);
        final resolved = ScryfallCardMapper.toResolved(
          json,
          key: const CardKey('x-1'),
          faces: const FaceExtractor(),
        )!;
        expect(resolved.illustration?.frame, '2015', reason: f);
        expect(Printing.fromJson(json)!.illustration?.frame, '2015', reason: f);
      }
      final flip = ScryfallCardMapper.toResolved(
        scryfallFixture('flip'),
        key: const CardKey('x-1'),
        faces: const FaceExtractor(),
      )!;
      expect(flip.illustration, isNull);
    });
  });
}
