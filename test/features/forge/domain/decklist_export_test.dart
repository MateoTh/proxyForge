import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  group('printedDecklist (FT-019)', () {
    test('AC-1 - Canonical names, definitive printings, merged quantities', () {
      final bolt = ResolvedCard(
        key: const CardKey('2ed-162'),
        name: 'Lightning Bolt',
        faces: [face(FaceSide.front)],
        set: '2ed',
        number: '162',
      );
      final delver = ResolvedCard(
        key: const CardKey('isd-51'),
        name: 'Delver of Secrets // Insectile Aberration',
        faces: [face(FaceSide.front), face(FaceSide.back)],
        set: 'isd',
        number: '51',
      );
      const ringLine = DeckEntry(qty: 1, name: 'Sol Ring');
      final ring = ResolvedCard(
        key: ringLine.key,
        name: 'Sol Ring',
        faces: [face(FaceSide.front)],
        set: 'c21',
        number: '263',
      );
      const entries = [
        DeckEntry(
          qty: 3,
          name: 'lightning bolt',
          setCode: '2ed',
          number: '162',
        ),
        DeckEntry(
          qty: 1,
          name: 'Delver of Secrets',
          setCode: 'isd',
          number: '51',
        ),
        DeckEntry(qty: 1, name: 'Sol Ring'),
        DeckEntry(qty: 1, name: 'Ghost', setCode: 'xxx', number: '1'),
        DeckEntry(
          qty: 1,
          name: 'lightning bolt',
          setCode: '2ed',
          number: '162',
        ),
      ];

      final text = printedDecklist(entries, {
        bolt.key: bolt,
        delver.key: delver,
        ring.key: ring,
      });

      expect(
        text,
        '4 Lightning Bolt (2ED) 162\n'
        '1 Delver of Secrets // Insectile Aberration (ISD) 51\n'
        '1 Sol Ring (C21) 263\n',
      );
    });

    test(
      'AC-1 - Falls back to the line set/number, then to the name alone',
      () {
        final bolt = ResolvedCard(
          key: const CardKey('2ed-162'),
          name: 'Lightning Bolt',
          faces: [face(FaceSide.front)],
        );
        final bare = ResolvedCard(
          key: const DeckEntry(qty: 1, name: 'Sol Ring').key,
          name: 'Sol Ring',
          faces: [face(FaceSide.front)],
        );
        const entries = [
          DeckEntry(
            qty: 2,
            name: 'Lightning Bolt',
            setCode: '2ed',
            number: '162',
          ),
          DeckEntry(qty: 1, name: 'Sol Ring'),
        ];

        expect(
          printedDecklist(entries, {bolt.key: bolt, bare.key: bare}),
          '2 Lightning Bolt (2ED) 162\n1 Sol Ring\n',
        );
        expect(printedDecklist(entries, const {}), '');
      },
    );
  });
}
