import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugipedia_wikitext.dart';

String _wikitext(String file) {
  final json = jsonDecode(
    File('test/fixtures/yugioh/yugipedia/$file.json').readAsStringSync(),
  ) as Map;
  final page = ((json['query'] as Map)['pages'] as List).first as Map;
  final slots = ((page['revisions'] as List).first as Map)['slots'] as Map;
  return (slots['main'] as Map)['content'] as String;
}

/// FT-118 AC-10 : les artworks d'une carte, lus dans le champ `image` du
/// gabarit `CardTable2` de sa page Yugipedia.
void main() {
  test('Ash Blossom: three artworks, their number and their file', () {
    expect(yugipediaArtworks(_wikitext('wikitext_ash-blossom')), [
      (number: 1, file: 'AshBlossomJoyousSpring-LAVD-EN-C-1E.png'),
      (number: 2, file: 'AshBlossomJoyousSpring-RA04-EN-SR-1E.png'),
      (number: 3, file: 'AshBlossomJoyousSpring-RA05-EN-UR-1E.png'),
    ]);
  });

  test('Dark Magician: 19 artworks, the comment and number 3 skipped', () {
    final artworks = yugipediaArtworks(_wikitext('wikitext_dark-magician'));
    expect(artworks, hasLength(19));
    expect(artworks.map((a) => a.number), [
      1,
      2,
      for (var n = 4; n <= 20; n++) n,
    ]);
    expect(artworks.first.file, 'DarkMagician-TN23-EN-QCScR-LE.png');
    expect(
      artworks.singleWhere((a) => a.number == 17).file,
      'DarkMagician-RA05-EN-UR-1E.png',
    );
    expect(artworks.last.file, 'DarkMagician-YAC1-JP-UR-MangaStyle-Color.png');
  });

  test('a single image on the line of the field is artwork 1', () {
    expect(
      yugipediaArtworks(
        '{{CardTable2\n| image = LinkSpider-MP24-EN-QCScR-1E.png\n| atk = 1000\n}}',
      ),
      [(number: 1, file: 'LinkSpider-MP24-EN-QCScR-1E.png')],
    );
  });

  test('no image field, or nothing readable: no artwork', () {
    expect(yugipediaArtworks(''), isEmpty);
    expect(yugipediaArtworks('{{CardTable2\n| atk = 1000\n}}'), isEmpty);
    expect(
      yugipediaArtworks('{{CardTable2\n| image = \n| atk = 1\n}}'),
      isEmpty,
    );
  });

  test('scan naming: <Name>-<SET>-<LANGUAGE>-…', () {
    for (final ok in [
      'DarkMagician-RA05-EN-UR-1E.png',
      'SheepToken-TK05-JP-R-Blue.png',
      'Typhoon-SGX4-NA-C-1E.png',
      'DarkMagician-PPC1-JP-C.png',
      'Foo-LOB-EN.jpg',
    ]) {
      expect(isYugipediaScan(ok), isTrue, reason: ok);
    }
    for (final ko in [
      'DarkMagician-MADU-EN-VG-artwork.png',
      'DarkMagician-OW-3.png',
      'DarkMagician-DAR.png',
      'Back-EN.png',
      'Logo.svg',
    ]) {
      expect(isYugipediaScan(ko), isFalse, reason: ko);
    }
  });
}
