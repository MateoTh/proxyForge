import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_printing.dart';

/// FT-124 AC-2 : `full_art` de Scryfall → `Printing.fullArt`.
Map<String, Object?> _json({Object? fullArt}) => {
  'object': 'card',
  'name': 'Plains',
  'set': 'dsk',
  'set_name': 'Duskmourn',
  'collector_number': '272',
  'lang': 'en',
  'artist': 'Dan Mumford',
  'released_at': '2024-09-27',
  'games': ['paper'],
  'layout': 'normal',
  'border_color': 'black',
  'image_uris': {'normal': 'https://c/normal/dsk-272.jpg'},
  'full_art': ?fullArt,
};

void main() {
  test('FT-124 AC-2 — full_art true gives fullArt', () {
    expect(ScryfallPrinting.fromJson(_json(fullArt: true))!.fullArt, isTrue);
  });

  test('FT-124 AC-2 — false or missing gives false', () {
    expect(ScryfallPrinting.fromJson(_json(fullArt: false))!.fullArt, isFalse);
    expect(ScryfallPrinting.fromJson(_json())!.fullArt, isFalse);
  });
}
