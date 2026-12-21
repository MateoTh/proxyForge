import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';

/// 63 × 88, bord bleu de 8 px, intérieur rouge ; coins de 3 × 3 transparents
/// (FT-131 : le fond perdu prolonge l'image, les coins prennent la couleur
/// pleine du bord voisin).
Uint8List cardWithTransparentCorners() {
  final im = img.Image(width: 63, height: 88, numChannels: 4);
  for (final px in im) {
    final corner = (px.x < 3 || px.x > 59) && (px.y < 3 || px.y > 84);
    final border = px.x < 8 || px.y < 8 || px.x > 54 || px.y > 79;
    px
      ..r = corner || border ? 0 : 255
      ..g = 0
      ..b = corner ? 0 : (border ? 255 : 0)
      ..a = corner ? 0 : 255;
  }
  return img.encodePng(im);
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_jpg_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String write(String name, List<int> bytes) {
    final path = p.join(dir.path, name);
    File(path).writeAsBytesSync(bytes);
    return path;
  }

  bool blue(img.Pixel px) => px.b > 200 && px.r < 60 && px.g < 60;

  test('FT-131 AC-3 - The flat image includes the mirrored bleed', () async {
    final path = write('card.png', cardWithTransparentCorners());

    final flat = await flattenToJpeg(path, 3 / 63);

    expect((flat.width, flat.height), (69, 94));
    final out = img.decodeJpg(flat.bytes)!;
    expect((out.width, out.height), (69, 94));
    // Coin de la carte (anciennement transparent) et coin du fond perdu :
    // bleus comme le bord, jamais noirs.
    expect(blue(out.getPixel(3 + 1, 3 + 1)), isTrue);
    expect(blue(out.getPixel(0, 0)), isTrue);
    // Fond perdu le long du bord gauche : reflet du bord bleu.
    expect(blue(out.getPixel(1, 47)), isTrue);
    // Centre : rouge.
    final centre = out.getPixel(34, 47);
    expect(centre.r, greaterThan(200));
    expect([centre.g, centre.b], everyElement(lessThan(60)));
  });

  test('FT-131 AC-2 - Without bleed, corners are filled, size is kept', () {
    final flat = flattenBytes(cardWithTransparentCorners(), 0);

    expect((flat.width, flat.height), (63, 88));
    expect(blue(img.decodeJpg(flat.bytes)!.getPixel(1, 1)), isTrue);
  });

  test('FT-131 AC-3 - A JPEG without bleed nor correction is untouched', () {
    final src = img.Image(width: 16, height: 16, numChannels: 3)
      ..clear(img.ColorRgb8(0, 0, 255));
    final jpg = Uint8List.fromList(img.encodeJpg(src, quality: 80));

    final flat = flattenBytes(jpg, 0);

    expect(flat.bytes, jpg);
    expect((flat.width, flat.height), (16, 16));
  });

  test('FT-131 AC-3 - A JPEG with bleed is extended', () {
    final src = img.Image(width: 63, height: 88, numChannels: 3)
      ..clear(img.ColorRgb8(0, 0, 255));
    final jpg = Uint8List.fromList(img.encodeJpg(src, quality: 90));

    final flat = flattenBytes(jpg, 3 / 63);

    expect((flat.width, flat.height), (69, 94));
    expect(blue(img.decodeJpg(flat.bytes)!.getPixel(0, 0)), isTrue);
  });

  test('FT-131 AC-6 - The colour correction also applies to the bleed', () {
    final src = img.Image(width: 63, height: 88, numChannels: 3)
      ..clear(img.ColorRgb8(128, 128, 128));
    final png = Uint8List.fromList(img.encodePng(src));

    final flat = flattenBytes(
      png,
      3 / 63,
      color: const ColorCorrection(midtones: 30),
    );

    final out = img.decodeJpg(flat.bytes)!;
    final card = out.getPixel(34, 47);
    final bleed = out.getPixel(1, 1);
    expect((card.r - 128).abs(), greaterThan(8));
    expect((bleed.r - card.r).abs(), lessThan(4));
  });

  test('AC-2 - An unreadable file throws a FormatException', () async {
    final path = write('junk.png', 'not an image'.codeUnits);

    expect(() => flattenToJpeg(path, 0), throwsA(isA<FormatException>()));
  });
}
