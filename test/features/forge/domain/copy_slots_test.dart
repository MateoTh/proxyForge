import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/copy_slots.dart';

// FT-122 AC-1 : places des exemplaires d'une carte (l'art de chacun, dans
// l'ordre de l'éventail). Les arts sont ici de simples codes.
const otj = 'OTJ 272';
const blb = 'BLB 262';
const dsk = 'DSK 272';

List<String> times(String art, int n) => List.filled(n, art);

void main() {
  group('FT-122 AC-1 CopySlots.initial', () {
    test('lines of the decklist, in grid order', () {
      expect(CopySlots.initial(const [CopyCount(otj, 4), CopyCount(blb, 7)]), [
        ...times(otj, 4),
        ...times(blb, 7),
      ]);
    });

    test('no group, no copy', () {
      expect(CopySlots.initial<String>(const []), isEmpty);
    });
  });

  group('FT-122 AC-1 CopySlots.assign', () {
    test('one copy changes art without moving', () {
      final slots = CopySlots.assign(times(otj, 11), 4, blb);
      expect(slots, [...times(otj, 4), blb, ...times(otj, 6)]);
    });

    test('out of bounds leaves the copies unchanged', () {
      final slots = times(otj, 3);
      expect(CopySlots.assign(slots, 3, blb), slots);
      expect(CopySlots.assign(slots, -1, blb), slots);
    });

    test('does not change its input', () {
      final slots = times(otj, 2);
      CopySlots.assign(slots, 0, blb);
      expect(slots, times(otj, 2));
    });
  });

  group('FT-122 AC-1 CopySlots.assignAll', () {
    test('every copy takes the art', () {
      final slots = [...times(blb, 4), ...times(dsk, 3), ...times(otj, 4)];
      expect(CopySlots.assignAll(slots, blb), times(blb, 11));
    });
  });

  group('FT-122 AC-1 CopySlots.lines', () {
    test('distinct arts in order of first appearance, with their count', () {
      expect(CopySlots.lines([...times(otj, 4), blb, ...times(otj, 6)]), const [
        CopyCount(otj, 10),
        CopyCount(blb, 1),
      ]);
    });

    test('three arts, 4 + 3 + 4', () {
      expect(
        CopySlots.lines([...times(blb, 4), ...times(dsk, 3), ...times(otj, 4)]),
        const [CopyCount(blb, 4), CopyCount(dsk, 3), CopyCount(otj, 4)],
      );
    });
  });

  group('FT-122 AC-1 CopySlots.others (déjà appliqués)', () {
    final slots = [...times(blb, 4), ...times(dsk, 3), ...times(otj, 4)];

    test('arts carried by the other copies, different from the open one', () {
      expect(CopySlots.others(slots, 0), const [
        CopyCount(dsk, 3),
        CopyCount(otj, 4),
      ]);
      expect(CopySlots.others(slots, 5), const [
        CopyCount(blb, 4),
        CopyCount(otj, 4),
      ]);
    });

    test('nothing when every copy carries the same art', () {
      expect(CopySlots.others(times(otj, 11), 3), isEmpty);
    });

    test('out of bounds: nothing', () {
      expect(CopySlots.others(slots, 11), isEmpty);
    });
  });

  group('FT-122 AC-1 CopySlots.reconcile', () {
    test('keeps compatible places', () {
      final slots = [blb, ...times(otj, 10)];
      expect(
        CopySlots.reconcile(slots, const [
          CopyCount(otj, 10),
          CopyCount(blb, 1),
        ]),
        slots,
      );
    });

    test('recomputes from the groups when the counts differ', () {
      final slots = [blb, ...times(otj, 10)];
      expect(
        CopySlots.reconcile(slots, const [CopyCount(otj, 11)]),
        times(otj, 11),
      );
    });

    test('no places yet: initial', () {
      expect(
        CopySlots.reconcile(const <String>[], const [
          CopyCount(otj, 2),
          CopyCount(blb, 1),
        ]),
        [otj, otj, blb],
      );
    });

    test('an art renamed one for one keeps its places', () {
      // Un design remplacé (nouvel id) ou une image manquante gardée.
      final slots = [otj, 'perso-1', otj, 'perso-1'];
      expect(
        CopySlots.reconcile(slots, const [
          CopyCount(otj, 2),
          CopyCount('perso-2', 2),
        ]),
        [otj, 'perso-2', otj, 'perso-2'],
      );
    });

    test('an ambiguous renaming recomputes', () {
      final slots = [otj, 'a', 'b', 'b'];
      expect(
        CopySlots.reconcile(slots, const [
          CopyCount(otj, 1),
          CopyCount('c', 3),
        ]),
        [otj, 'c', 'c', 'c'],
      );
    });
  });
}
