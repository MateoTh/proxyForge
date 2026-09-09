import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/zip_entry.dart';
import 'package:proxyforge/features/forge/domain/zip_naming.dart';
import 'package:proxyforge/features/forge/domain/zip_planner.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

ResolvedCard card(String key, String name, {bool dfc = false}) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [face(FaceSide.front), if (dfc) face(FaceSide.back)],
);

Map<(CardKey, FaceSide), String> images(Iterable<ResolvedCard> cards) => {
  for (final c in cards)
    for (final f in c.faces)
      (c.key, f.side):
          '/c/${c.key.value}${f.side == FaceSide.back ? '-back' : ''}.png',
};

const planner = ZipPlanner();

void main() {
  group('ZipPlanner', () {
    test(
      'AC-1 - Copies are numbered per unique card, merged across entries',
      () {
        const e4 = DeckEntry(
          qty: 4,
          name: 'Lightning Bolt',
          setCode: '2ed',
          number: '162',
        );
        const e1 = DeckEntry(
          qty: 1,
          name: 'Lightning Bolt',
          setCode: '2ed',
          number: '162',
        );
        final bolt = card('2ed-162', 'Lightning Bolt');

        final plan = planner.plan(
          entries: [e4, e1],
          resolved: {bolt.key: bolt},
          images: images([bolt]),
          backSuffix: ' (back)',
        );

        expect(plan.map((z) => z.arcname), [
          for (var i = 1; i <= 5; i++) 'Lightning Bolt [$i].png',
        ]);
        expect(plan.map((z) => z.sourcePath).toSet(), {'/c/2ed-162.png'});
      },
    );

    test('AC-1 - A single copy has no index', () {
      const e = DeckEntry(
        qty: 1,
        name: 'Sol Ring',
        setCode: 'c21',
        number: '263',
      );
      final ring = card('c21-263', 'Sol Ring');

      final plan = planner.plan(
        entries: [e],
        resolved: {ring.key: ring},
        images: images([ring]),
        backSuffix: ' (back)',
      );

      expect(plan, [
        const ZipEntry(arcname: 'Sol Ring.png', sourcePath: '/c/c21-263.png'),
      ]);
    });

    test(
      'AC-2 - Double-faced card: faces then copies, suffix after the index',
      () {
        const e = DeckEntry(
          qty: 2,
          name: 'Delver of Secrets',
          setCode: 'isd',
          number: '51',
        );
        final delver = card(
          'isd-51',
          'Delver of Secrets // Insectile Aberration',
          dfc: true,
        );

        List<String> names(String suffix) => planner
            .plan(
              entries: [e],
              resolved: {delver.key: delver},
              images: images([delver]),
              backSuffix: suffix,
            )
            .map((z) => z.arcname)
            .toList();

        expect(names(' (back)'), [
          'Delver of Secrets Insectile Aberration [1].png',
          'Delver of Secrets Insectile Aberration [2].png',
          'Delver of Secrets Insectile Aberration [1] (back).png',
          'Delver of Secrets Insectile Aberration [2] (back).png',
        ]);
        expect(
          names('_back')[2],
          'Delver of Secrets Insectile Aberration [1]_back.png',
        );
        expect(
          names('')[2],
          'Delver of Secrets Insectile Aberration [1] (back).png',
          reason: 'empty suffix is forced back to " (back)"',
        );
      },
    );

    test('AC-2 - Back face reads from the back image', () {
      const e = DeckEntry(
        qty: 1,
        name: 'Delver of Secrets',
        setCode: 'isd',
        number: '51',
      );
      final delver = card('isd-51', 'Delver', dfc: true);

      final plan = planner.plan(
        entries: [e],
        resolved: {delver.key: delver},
        images: images([delver]),
        backSuffix: ' (back)',
      );

      expect(plan, const [
        ZipEntry(arcname: 'Delver.png', sourcePath: '/c/isd-51.png'),
        ZipEntry(
          arcname: 'Delver (back).png',
          sourcePath: '/c/isd-51-back.png',
        ),
      ]);
    });

    test('FT-023 AC-6 - A pair writes the back token under the front name', () {
      const pair = DeckEntry(
        qty: 2,
        name: 'Treasure',
        setCode: 'tafr',
        number: '15',
        back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
      );
      final treasure = card('tafr-15', 'Treasure');
      final soldier = card('tmkc-3', 'Soldier');

      final plan = planner.plan(
        entries: [pair],
        resolved: {treasure.key: treasure, soldier.key: soldier},
        images: images([treasure, soldier]),
        backSuffix: ' (back)',
      );

      expect(plan, const [
        ZipEntry(arcname: 'Treasure [1].png', sourcePath: '/c/tafr-15.png'),
        ZipEntry(
          arcname: 'Treasure [1] (back).png',
          sourcePath: '/c/tmkc-3.png',
        ),
        ZipEntry(arcname: 'Treasure [2].png', sourcePath: '/c/tafr-15.png'),
        ZipEntry(
          arcname: 'Treasure [2] (back).png',
          sourcePath: '/c/tmkc-3.png',
        ),
      ]);
    });

    test('AC-3 - Unresolved entries are skipped', () {
      const found = DeckEntry(
        qty: 1,
        name: 'Sol Ring',
        setCode: 'c21',
        number: '263',
      );
      const missing = DeckEntry(
        qty: 1,
        name: 'Nope',
        setCode: 'xxx',
        number: '1',
      );
      final ring = card('c21-263', 'Sol Ring');

      final plan = planner.plan(
        entries: [missing, found],
        resolved: {ring.key: ring},
        images: images([ring]),
        backSuffix: ' (back)',
      );

      expect(plan.map((z) => z.arcname), ['Sol Ring.png']);
    });

    test('AC-4 - Strict sanitizing', () {
      final cases = {
        'CON': '_CON.png',
        'Name. ': 'Name.png',
        'A<b>:c': 'Abc.png',
        'Fire // Ice': 'Fire Ice.png',
        'com1': '_com1.png',
      };
      var i = 0;
      for (final MapEntry(key: name, value: expected) in cases.entries) {
        i++;
        final e = DeckEntry(qty: 1, name: name, setCode: 'tst', number: '$i');
        final c = card('tst-$i', name);
        final plan = planner.plan(
          entries: [e],
          resolved: {c.key: c},
          images: images([c]),
          backSuffix: ' (back)',
        );
        expect(plan.single.arcname, expected, reason: name);
      }
    });

    test('AC-4 - sanitizeZipName is exposed and idempotent', () {
      expect(sanitizeZipName('LPT9'), '_LPT9');
      expect(sanitizeZipName('ok name'), 'ok name');
      expect(sanitizeZipName(sanitizeZipName('Name. ')), 'Name');
    });

    test('AC-5 - Homonyms are qualified by set and number', () {
      const a = DeckEntry(
        qty: 1,
        name: 'Lightning Bolt',
        setCode: '2ed',
        number: '162',
      );
      const b = DeckEntry(
        qty: 1,
        name: 'Lightning Bolt',
        setCode: 'msc',
        number: '806',
      );
      final ca = card('2ed-162', 'Lightning Bolt');
      final cb = card('msc-806', 'Lightning Bolt');

      final plan = planner.plan(
        entries: [a, b],
        resolved: {ca.key: ca, cb.key: cb},
        images: images([ca, cb]),
        backSuffix: ' (back)',
      );

      expect(plan.map((z) => z.arcname), [
        'Lightning Bolt (2ED 162).png',
        'Lightning Bolt (MSC 806).png',
      ]);
    });

    test('AC-5 - A name-keyed homonym is left unqualified', () {
      const byName = DeckEntry(qty: 1, name: 'Lightning Bolt');
      const bySet = DeckEntry(
        qty: 1,
        name: 'Lightning Bolt',
        setCode: 'msc',
        number: '806',
      );
      final cn = card('name-Lightning Bolt', 'Lightning Bolt');
      final cs = card('msc-806', 'Lightning Bolt');

      final plan = planner.plan(
        entries: [byName, bySet],
        resolved: {cn.key: cn, cs.key: cs},
        images: images([cn, cs]),
        backSuffix: ' (back)',
      );

      expect(plan.map((z) => z.arcname), [
        'Lightning Bolt.png',
        'Lightning Bolt (MSC 806).png',
      ]);
    });
  });

  test('zipFileName accepts a qualifier between name and index', () {
    expect(
      zipFileName(
        name: 'Lightning Bolt',
        copyIndex: 2,
        qty: 4,
        back: false,
        backSuffix: ' (back)',
        qualifier: '(2ED 162)',
      ),
      'Lightning Bolt (2ED 162) [2].png',
    );
  });
}
