import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/deck_copies.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';

ResolvedCard card(String key, String name) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/$key.png')),
  ],
);

const soldierRef = CardRef(name: 'Soldier', setCode: 'tmkc', number: '3');
const ghostRef = CardRef(name: 'Ghost', setCode: 'xxx', number: '1');

DeckEntry treasure(int qty, {CardRef? back}) => DeckEntry(
  qty: qty,
  name: 'Treasure',
  setCode: 'tafr',
  number: '15',
  back: back,
);

void main() {
  final resolved = {
    const CardKey('tafr-15'): card('tafr-15', 'Treasure'),
    const CardKey('tmkc-3'): card('tmkc-3', 'Soldier'),
  };

  test(
    'FT-023 AC-3 - Copies merge by (front, back) in first-appearance order',
    () {
      final copies = mergedCopies([
        treasure(2, back: soldierRef),
        treasure(1),
        treasure(1, back: soldierRef),
        const DeckEntry(
          qty: 1,
          name: 'Ghost',
          setCode: 'xxx',
          number: '1',
          back: soldierRef,
        ),
      ], resolved);

      expect(copies, const [
        CopySpec(front: CardKey('tafr-15'), back: CardKey('tmkc-3'), qty: 3),
        CopySpec(front: CardKey('tafr-15'), back: null, qty: 1),
      ]);
    },
  );

  test('FT-023 AC-3 - An unresolved back makes a single-sided copy', () {
    final copies = mergedCopies([
      treasure(1, back: ghostRef),
      treasure(1),
    ], resolved);

    expect(copies, const [
      CopySpec(front: CardKey('tafr-15'), back: null, qty: 2),
    ]);
  });

  test('FT-023 AC-3 - Nothing resolved, no copies', () {
    expect(mergedCopies([treasure(1)], const {}), isEmpty);
  });
}
