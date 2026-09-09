import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

void main() {
  group('printedDecklist — section // Jetons (FT-021)', () {
    final bolt = ResolvedCard(
      key: const CardKey('2ed-162'),
      name: 'Lightning Bolt',
      faces: [face(FaceSide.front)],
      set: '2ed',
      number: '162',
    );
    final treasure = ResolvedCard(
      key: const CardKey('tafr-15'),
      name: 'Treasure',
      faces: [face(FaceSide.front)],
      set: 'tafr',
      number: '15',
      kind: CardKind.token,
    );
    const boltLine = DeckEntry(
      qty: 4,
      name: 'Lightning Bolt',
      setCode: '2ed',
      number: '162',
    );
    const treasureLine = DeckEntry(
      qty: 1,
      name: 'Treasure',
      setCode: 'tafr',
      number: '15',
      section: DeckSection.tokens,
    );

    test('AC-4 - Extras go under a // Jetons header after a blank line', () {
      final text = printedDecklist(
        [boltLine, treasureLine],
        {bolt.key: bolt, treasure.key: treasure},
      );
      expect(
        text,
        '4 Lightning Bolt (2ED) 162\n'
        '\n'
        '// Jetons\n'
        '1 Treasure (TAFR) 15\n',
      );
    });

    test('FT-023 AC-7 - A pair is exported as « A (SET) n // B (SET) n »', () {
      final soldier = ResolvedCard(
        key: const CardKey('tmkc-3'),
        name: 'Soldier',
        faces: [face(FaceSide.front)],
        set: 'tmkc',
        number: '3',
        kind: CardKind.token,
      );
      const pair = DeckEntry(
        qty: 2,
        name: 'Treasure',
        setCode: 'tafr',
        number: '15',
        back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
        section: DeckSection.tokens,
      );
      final text = printedDecklist(
        [boltLine, pair, treasureLine],
        {bolt.key: bolt, treasure.key: treasure, soldier.key: soldier},
      );
      expect(
        text,
        '4 Lightning Bolt (2ED) 162\n'
        '\n'
        '// Jetons\n'
        '2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n'
        '1 Treasure (TAFR) 15\n',
      );
    });

    test('AC-4 - Partition follows the resolved kind, not the entry section', () {
      // Le jeton écrit avant les cartes, sans section : il finit quand même
      // sous // Jetons ; une vraie carte écrite sous // Jetons reste une carte.
      const looseTreasure = DeckEntry(
        qty: 2,
        name: 'Treasure',
        setCode: 'tafr',
        number: '15',
      );
      const boltInTokens = DeckEntry(
        qty: 1,
        name: 'Lightning Bolt',
        setCode: '2ed',
        number: '162',
        section: DeckSection.tokens,
      );
      final text = printedDecklist(
        [looseTreasure, boltInTokens],
        {bolt.key: bolt, treasure.key: treasure},
      );
      expect(
        text,
        '1 Lightning Bolt (2ED) 162\n'
        '\n'
        '// Jetons\n'
        '2 Treasure (TAFR) 15\n',
      );
    });

    test('AC-4 - Extras only start with the header; no extras, no header', () {
      expect(
        printedDecklist([treasureLine], {treasure.key: treasure}),
        '// Jetons\n1 Treasure (TAFR) 15\n',
      );
      expect(
        printedDecklist([boltLine], {bolt.key: bolt}),
        '4 Lightning Bolt (2ED) 162\n',
      );
    });
  });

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
