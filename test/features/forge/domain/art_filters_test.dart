import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';

/// FT-124 AC-1 : filtres des impressions (domaine pur).
Printing _p(
  String set,
  String number, {
  String? setName,
  String? artist = 'A',
  DateTime? released,
  bool fullArt = false,
  String? border,
  List<String> effects = const [],
}) => Printing(
  set: set,
  setName: setName ?? set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Plains',
  printedName: null,
  artist: artist,
  frameEffects: effects,
  releasedAt: released ?? DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/$set-$number.jpg'),
  layout: 'normal',
  borderColor: border,
  fullArt: fullArt,
);

ArtworkVariant _v(Printing p) => ArtworkVariant(
  set: p.set,
  number: p.number,
  languages: {'en': p},
  isCurrent: false,
);

final _plains = [
  _v(
    _p(
      'dsk',
      '278',
      setName: 'Duskmourn',
      artist: 'Josu Hernaiz',
      released: DateTime(2024, 9),
    ),
  ),
  _v(
    _p(
      'dsk',
      '272',
      setName: 'Duskmourn',
      artist: 'Dan Mumford',
      released: DateTime(2024, 9),
      fullArt: true,
    ),
  ),
  _v(
    _p(
      'blb',
      '262',
      setName: 'Bloomburrow',
      artist: 'Carlos Palma Cruchaga',
      released: DateTime(2024, 8),
      fullArt: true,
    ),
  ),
  _v(
    _p(
      'blb',
      '369',
      setName: 'Bloomburrow',
      artist: 'Piotr Dura',
      released: DateTime(2024, 8),
    ),
  ),
  _v(
    _p(
      'otj',
      '272',
      setName: 'Outlaws of Thunder Junction',
      artist: 'Salvatorre Zee Yazzie',
      released: DateTime(2024, 4),
      fullArt: true,
    ),
  ),
  _v(
    _p(
      'otj',
      '278',
      setName: 'Outlaws of Thunder Junction',
      artist: 'Adam Paquette',
      released: DateTime(2024, 4),
    ),
  ),
];

List<String> _keys(List<ArtworkVariant> vs) => [
  for (final v in vs) v.key.value,
];

void main() {
  group('FT-124 AC-1 — isFullArt', () {
    test(
      'Scryfall full_art',
      () => expect(isFullArt(_p('x', '1', fullArt: true)), isTrue),
    );
    test('Borderless counts', () {
      expect(isFullArt(_p('x', '1', border: 'borderless')), isTrue);
    });
    test('Lorcana Enchantée counts', () {
      expect(isFullArt(_p('x', '1', effects: const ['enchanted'])), isTrue);
    });
    test('A plain printing does not', () {
      expect(isFullArt(_p('x', '1', border: 'black')), isFalse);
      expect(isFullArt(_p('x', '1', effects: const ['inverted'])), isFalse);
    });
  });

  group('FT-124 AC-1 — options', () {
    test('Sets newest first, named, unique; artists sorted', () {
      final o = ArtFilterOptions.of(_plains);
      expect(o.fullArt, isTrue);
      expect(
        [for (final s in o.sets) '${s.code} · ${s.name}'],
        [
          'dsk · Duskmourn',
          'blb · Bloomburrow',
          'otj · Outlaws of Thunder Junction',
        ],
      );
      expect(o.artists, [
        'Adam Paquette',
        'Carlos Palma Cruchaga',
        'Dan Mumford',
        'Josu Hernaiz',
        'Piotr Dura',
        'Salvatorre Zee Yazzie',
      ]);
    });

    test('Under two values a list is empty; no full art, no checkbox', () {
      final o = ArtFilterOptions.of([
        _v(_p('paf', '54', setName: 'Paldean Fates', artist: 'Illus A')),
        _v(_p('paf', '234', setName: 'Paldean Fates', artist: 'Illus A')),
      ]);
      expect(o.fullArt, isFalse);
      expect(o.sets, isEmpty);
      expect(o.artists, isEmpty);
    });

    test('Yu-Gi-Oh!: unnamed sets and no artist give nothing', () {
      final o = ArtFilterOptions.of([
        _v(_p('ygo', '1', setName: '', artist: null)),
        _v(_p('art', '2', setName: '', artist: null)),
      ]);
      expect(o.sets, isEmpty);
      expect(o.artists, isEmpty);
    });
  });

  group('FT-124 AC-1 — apply', () {
    test('No filter keeps everything, in order', () {
      expect(ArtFilters.none.active, 0);
      expect(_keys(ArtFilters.none.apply(_plains)), _keys(_plains));
    });

    test('The three filters combine', () {
      const f = ArtFilters(fullArt: true, set: 'dsk');
      expect(f.active, 2);
      expect(_keys(f.apply(_plains)), ['dsk-272']);
      final g = f.copyWith(artist: 'Dan Mumford');
      expect(g.active, 3);
      expect(_keys(g.apply(_plains)), ['dsk-272']);
      expect(
        _keys(
          const ArtFilters(set: 'otj', artist: 'Dan Mumford').apply(_plains),
        ),
        isEmpty,
      );
      expect(_keys(const ArtFilters(fullArt: true).apply(_plains)), [
        'dsk-272',
        'blb-262',
        'otj-272',
      ]);
    });

    test('copyWith can remove a filter', () {
      const f = ArtFilters(set: 'dsk', artist: 'Dan Mumford');
      expect(f.copyWith(set: null).set, isNull);
      expect(f.copyWith(set: null).artist, 'Dan Mumford');
    });
  });
}
