import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/mpc/mpc_filters.dart';

import '../../../../support/mpc_fakes.dart';

/// FT-138 AC-3 : filtres et tri de la section, tout en local.
void main() {
  final images = [
    mpcImage('a', creator: 'Nyx', dpi: 310),
    mpcImage('b', creator: 'dom', dpi: 1200, tags: ['Art', 'Custom Art']),
    mpcImage('c', creator: 'Lune', dpi: 800),
    mpcImage('d', creator: 'Nyx', dpi: 1200),
    mpcImage('e', creator: 'dom', dpi: 800),
  ];
  List<String> ids(MpcFilters f) => [for (final i in f.apply(images)) i.id];

  test('without filters, the finest first; the catalog order on demand', () {
    // La plus fine d'abord (choix de Matéo après son essai).
    expect(MpcFilters.none.sort, MpcSort.resolution);
    expect(ids(const MpcFilters(sort: MpcSort.catalog)), [
      'a',
      'b',
      'c',
      'd',
      'e',
    ]);
    expect(MpcFilters.none.isActive, isFalse);
  });

  test('minimum resolution includes its value', () {
    expect(ids(const MpcFilters(minimumDpi: 800)), ['b', 'd', 'c', 'e']);
    expect(MpcFilters.dpiChoices, [300, 600, 800, 1200]);
  });

  test('creator', () {
    expect(ids(const MpcFilters(creator: 'Nyx')), ['d', 'a']);
  });

  test('no altered art drops only the images tagged Custom Art', () {
    expect(ids(const MpcFilters(withoutCustomArt: true)), ['d', 'c', 'e', 'a']);
  });

  test('sorts keep the catalog order on ties', () {
    expect(ids(const MpcFilters(sort: MpcSort.resolution)), [
      'b',
      'd',
      'c',
      'e',
      'a',
    ]);
    expect(ids(const MpcFilters(sort: MpcSort.creator)), [
      'b',
      'e',
      'c',
      'a',
      'd',
    ]);
  });

  test('filters and sort combine; a sort alone is not a filter', () {
    expect(
      ids(
        const MpcFilters(
          minimumDpi: 800,
          withoutCustomArt: true,
          sort: MpcSort.resolution,
        ),
      ),
      ['d', 'c', 'e'],
    );
    expect(const MpcFilters(sort: MpcSort.creator).isActive, isFalse);
    expect(const MpcFilters(creator: 'dom').isActive, isTrue);
  });

  test('clearing the filters keeps the sort', () {
    expect(
      const MpcFilters(creator: 'dom', sort: MpcSort.creator).cleared,
      const MpcFilters(sort: MpcSort.creator),
    );
  });

  test('the creators of the results, alphabetical, with their count', () {
    expect(MpcFilters.creatorsOf(images), [
      ('dom', 2),
      ('Lune', 1),
      ('Nyx', 2),
    ]);
  });
}
