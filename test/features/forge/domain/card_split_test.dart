import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/card_split.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

const otj = CardKey('otj-272');
const blb = CardKey('blb-262');
const dsk = CardKey('dsk-272');

void main() {
  group('FT-065 AC-1 CardSplit.move', () {
    test('moving 6 of 11 creates a group right after the source', () {
      final r = CardSplit.move(
        const [SplitGroup(otj, 11)],
        from: otj,
        to: blb,
        count: 6,
      );
      expect(r.groups, const [SplitGroup(otj, 5), SplitGroup(blb, 6)]);
      expect(r.merged, isFalse);
    });

    test('moving every copy changes the printing in place', () {
      final r = CardSplit.move(
        const [SplitGroup(otj, 4), SplitGroup(dsk, 3), SplitGroup(blb, 4)],
        from: dsk,
        to: const CardKey('otj-278'),
        count: 3,
      );
      expect(r.groups, const [
        SplitGroup(otj, 4),
        SplitGroup(CardKey('otj-278'), 3),
        SplitGroup(blb, 4),
      ]);
      expect(
        CardSplit.move(
          const [SplitGroup(otj, 11)],
          from: otj,
          to: blb,
          count: 11,
        ).groups,
        const [SplitGroup(blb, 11)],
      );
    });

    test('moving onto a printing already carried merges', () {
      final r = CardSplit.move(
        const [SplitGroup(otj, 4), SplitGroup(blb, 4), SplitGroup(dsk, 3)],
        from: dsk,
        to: blb,
        count: 3,
      );
      expect(r.groups, const [SplitGroup(otj, 4), SplitGroup(blb, 7)]);
      expect(r.merged, isTrue);

      final partial = CardSplit.move(
        const [SplitGroup(otj, 5), SplitGroup(blb, 6)],
        from: otj,
        to: blb,
        count: 2,
      );
      expect(partial.groups, const [SplitGroup(otj, 3), SplitGroup(blb, 8)]);
      expect(partial.merged, isTrue);
    });

    test('count is clamped to [1, qty]; same target is a no-op', () {
      expect(
        CardSplit.move(
          const [SplitGroup(otj, 5), SplitGroup(blb, 6)],
          from: otj,
          to: dsk,
          count: 99,
        ).groups,
        const [SplitGroup(dsk, 5), SplitGroup(blb, 6)],
      );
      expect(
        CardSplit.move(
          const [SplitGroup(otj, 11)],
          from: otj,
          to: blb,
          count: 0,
        ).groups,
        const [SplitGroup(otj, 10), SplitGroup(blb, 1)],
      );
      final same = CardSplit.move(
        const [SplitGroup(otj, 11)],
        from: otj,
        to: otj,
        count: 4,
      );
      expect(same.groups, const [SplitGroup(otj, 11)]);
      expect(same.merged, isFalse);
    });
  });

  group('FT-065 AC-1 CardSplit.regroup', () {
    test('everything goes onto one printing', () {
      expect(
        CardSplit.regroup(const [
          SplitGroup(otj, 4),
          SplitGroup(blb, 7),
        ], onto: otj),
        const [SplitGroup(otj, 11)],
      );
    });
  });
}
