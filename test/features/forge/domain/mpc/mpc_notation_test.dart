import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_art.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_binding.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_notation.dart';

const _parser = DecklistParser();

ResolvedCard _card(
  String set,
  String number,
  String name, {
  bool back = false,
  CardKind kind = CardKind.card,
}) => ResolvedCard(
  key: CardKey('$set-$number'),
  name: name,
  set: set,
  number: number,
  kind: kind,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$set.png')),
    if (back)
      CardFace(side: FaceSide.back, imageUrl: Uri.parse('https://c/b.png')),
  ],
);

/// FT-138 AC-10, AC-25 : la notation d'un art MPC dans la decklist.
void main() {
  const dom = MpcArt(id: 'abc_1-2', creator: 'Dom');
  const nyx = MpcArt(id: 'Zz9', creator: 'Nyx');

  test('AC-10: a line is read, then rewritten with only its quantity '
      'changed', () {
    const line = '2 Sol Ring (C21) 263 [Ramp] [fr] [mpc: abc_1-2 Dom]';
    final entry = _parser.parseLine(line)!;
    expect(entry.mpc, dom);
    expect(entry.mpcBack, isNull);
    expect(entry.lang, CardLanguage.fr);
    expect(
      entry.key,
      const CardKey('c21-263'),
      reason: 'resolution still looks for the printing',
    );
    expect(
      rewriteCardLines(
        line,
        lineKeys: {entry.key},
        groups: const [
          CardLine(
            qty: 3,
            set: 'c21',
            number: '263',
            lang: CardLanguage.fr,
            mpc: dom,
          ),
        ],
      ),
      '3 Sol Ring (C21) 263 [Ramp] [fr] [mpc: abc_1-2 Dom]',
    );
  });

  test('AC-10: both faces are read and written', () {
    const line =
        '1 Delver of Secrets (ISD) 51 [mpc: abc_1-2 Dom] [mpc-verso: Zz9 Nyx]';
    final entry = _parser.parseLine(line)!;
    expect((entry.mpc, entry.mpcBack), (dom, nyx));
    expect(mpcTags(dom, nyx), ' [mpc: abc_1-2 Dom] [mpc-verso: Zz9 Nyx]');
    expect(mpcTags(null, nyx), ' [mpc-verso: Zz9 Nyx]');
    expect(mpcTags(null, null), '');
  });

  test('AC-10: brackets in a creator name become parentheses', () {
    final gavin = MpcArt.of(id: 'g1', creator: '[Gavin]');
    expect(gavin.creator, '(Gavin)');
    final entry = _parser.parseLine(
      '1 Sol Ring (C21) 263${mpcTags(gavin, null)}',
    );
    expect(entry!.mpc, gavin);
  });

  test('AC-10: a malformed tag or an unsafe identifier is ignored', () {
    for (final tag in [
      '[mpc: ]',
      '[mpc:]',
      '[mpc: abc]',
      '[mpc: ../x Dom]',
      '[mpc: a/b Dom]',
      '[mpc: a?b Dom]',
      '[mpc]',
    ]) {
      final entry = _parser.parseLine('1 Sol Ring (C21) 263 $tag');
      expect(entry, isNotNull, reason: tag);
      expect(entry!.mpc, isNull, reason: tag);
      expect(entry.key, const CardKey('c21-263'), reason: tag);
    }
  });

  test('AC-10: each half of a token pair keeps its own art', () {
    const line =
        '2 Treasure (TAFR) 15 [mpc: abc_1-2 Dom] // Soldier (TMKC) 3 [mpc: Zz9 Nyx]';
    final entry = _parser.parseLine(line, section: DeckSection.tokens)!;
    expect(entry.mpc, dom);
    expect(entry.back!.mpc, nyx);
    final cards = {
      for (final c in [
        _card('tafr', '15', 'Treasure', kind: CardKind.token),
        _card('tmkc', '3', 'Soldier', kind: CardKind.token),
      ])
        c.key: c,
    };
    final bound = bindMpc([entry], cards);
    expect(
      printedDecklist(bound.entries, bound.resolved),
      '// Jetons\n$line\n',
    );
  });

  test('AC-10: the printed decklist keeps language and art', () {
    final entries = _parser
        .parse(
          '3 Lightning Bolt (2ED) 162\n'
          '1 Lightning Bolt (2ED) 162 [fr] [mpc: abc_1-2 Dom]\n',
        )
        .entries;
    final bolt = _card('2ed', '162', 'Lightning Bolt');
    final bound = bindMpc(entries, {bolt.key: bolt});
    expect(
      printedDecklist(bound.entries, bound.resolved),
      '3 Lightning Bolt (2ED) 162\n'
      '1 Lightning Bolt (2ED) 162 [fr] [mpc: abc_1-2 Dom]\n',
    );
  });

  test('AC-10: a rewritten line loses its tag when the group has none', () {
    expect(
      rewriteCardLines(
        '1 Lightning Bolt (2ED) 162 [mpc: abc_1-2 Dom] [mpc-verso: Zz9 Nyx]',
        lineKeys: {const CardKey('2ed-162')},
        groups: const [CardLine(qty: 1, set: 'm10', number: '146')],
      ),
      '1 Lightning Bolt (M10) 146',
    );
  });

  group('identity', () {
    final delver = _card('isd', '51', 'Delver', back: true);
    final other = _card('mid', '47', 'Delver', back: true);
    MpcBinding bind(String text) => bindMpc(_parser.parse(text).entries, {
      delver.key: delver,
      other.key: other,
    });

    test('AC-15: same front, different backs stay two arts', () {
      final b = bind(
        '1 Delver (ISD) 51 [mpc: A Dom] [mpc-verso: B Dom]\n'
        '1 Delver (ISD) 51 [mpc: A Dom] [mpc-verso: C Dom]\n'
        '1 Delver (MID) 47 [mpc: A Dom] [mpc-verso: B Dom]\n',
      );
      expect({for (final e in b.entries) e.key}, hasLength(3));
    });

    test('a bound card takes the art of each face, the rest stays', () {
      final b = bind('1 Delver (ISD) 51 [mpc: A Dom]\n');
      final card = b.resolved[b.entries.single.key]!;
      expect(
        card.faces.first.imageUrl,
        const MpcArt(id: 'A', creator: 'Dom').imageUrl,
      );
      expect(card.faces.first.source, CardFace.mpc);
      expect(card.faces.last, delver.faces.last);
      expect(b.arts, {
        (card.key, FaceSide.front): const MpcArt(id: 'A', creator: 'Dom'),
      });
      expect(b.bases[card.key], delver.key);
    });

    test('a back art on a single-faced card is ignored', () {
      final bolt = _card('2ed', '162', 'Lightning Bolt');
      final entries = _parser
          .parse('1 Lightning Bolt (2ED) 162 [mpc-verso: B Dom]')
          .entries;
      final b = bindMpc(entries, {bolt.key: bolt});
      expect(b.entries.single.key, bolt.key);
      expect(b.arts, isEmpty);
    });

    test('an entry bound to a personal design keeps the design', () {
      final entry = _parser
          .parseLine('1 Delver (ISD) 51 [perso: Alter] [mpc: A Dom]')!
          .withDesignId('d1');
      final b = bindMpc(
        [entry],
        {const CardKey('perso-d1'): delver, delver.key: delver},
      );
      expect(b.entries.single.key, const CardKey('perso-d1'));
    });

    test('a missing personal design lets the MPC art through', () {
      final b = bind('1 Delver (ISD) 51 [perso: Inconnu] [mpc: A Dom]\n');
      expect(b.arts.values.single.id, 'A');
    });
  });

  group('AC-25: a step changes the line of the given art', () {
    const text =
        '3 Lightning Bolt (2ED) 162\n'
        '1 Lightning Bolt (2ED) 162 [mpc: abc_1-2 Dom]\n';
    final keys = {const CardKey('2ed-162')};

    test('the printing', () {
      expect(
        stepCardLine(text, lineKeys: keys, delta: 1, art: const LineArt()),
        '4 Lightning Bolt (2ED) 162\n'
        '1 Lightning Bolt (2ED) 162 [mpc: abc_1-2 Dom]\n',
      );
    });

    test('the MPC art, down to its removal', () {
      expect(
        stepCardLine(
          text,
          lineKeys: keys,
          delta: -1,
          art: const LineArt(mpc: dom),
        ),
        '3 Lightning Bolt (2ED) 162\n',
      );
    });

    test('a personal design', () {
      expect(
        stepCardLine(
          '3 Bolt (2ED) 162\n1 Bolt (2ED) 162 [perso: Alter]\n',
          lineKeys: keys,
          delta: 1,
          art: const LineArt(design: 'alter'),
        ),
        '3 Bolt (2ED) 162\n2 Bolt (2ED) 162 [perso: Alter]\n',
      );
      expect(
        stepCardLine(
          '3 Bolt (2ED) 162\n1 Bolt (2ED) 162 [perso: Alter]\n',
          lineKeys: keys,
          delta: 1,
          art: const LineArt(),
        ),
        '4 Bolt (2ED) 162\n1 Bolt (2ED) 162 [perso: Alter]\n',
      );
    });
  });
}
