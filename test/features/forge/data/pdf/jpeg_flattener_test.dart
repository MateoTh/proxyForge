import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';

/// 16 × 16 rouge opaque, quadrant haut-gauche 8 × 8 transparent (un bloc
/// JPEG entier : pas de bavure de compression sur les pixels vérifiés).
Uint8List redWithTransparentCorner() {
  final im = img.Image(width: 16, height: 16, numChannels: 4);
  for (final px in im) {
    final transparent = px.x < 8 && px.y < 8;
    px
      ..r = transparent ? 0 : 255
      ..g = 0
      ..b = 0
      ..a = transparent ? 0 : 255;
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

  test(
    'AC-2 - Transparent corners take the bleed colour, size is kept',
    () async {
      final path = write('card.png', redWithTransparentCorner());

      final black = await flattenToJpeg(path, 0x000000);
      expect((black.width, black.height), (16, 16));
      final onBlack = img.decodeJpg(black.bytes)!;
      final corner = onBlack.getPixel(2, 2);
      expect([corner.r, corner.g, corner.b], everyElement(lessThan(40)));
      final red = onBlack.getPixel(12, 12);
      expect(red.r, greaterThan(200));
      expect([red.g, red.b], everyElement(lessThan(60)));

      final white = await flattenToJpeg(path, 0xFFFFFF);
      final onWhite = img.decodeJpg(white.bytes)!;
      final light = onWhite.getPixel(2, 2);
      expect([light.r, light.g, light.b], everyElement(greaterThan(215)));
    },
  );

  test('AC-2 - A JPEG source is passed through untouched', () async {
    final src = img.Image(width: 16, height: 16, numChannels: 3)
      ..clear(img.ColorRgb8(0, 0, 255));
    final jpg = img.encodeJpg(src, quality: 80);
    final path = write('back.jpg', jpg);

    final flat = await flattenToJpeg(path, 0x000000);

    expect(flat.bytes, jpg);
    expect((flat.width, flat.height), (16, 16));
  });

  test('AC-2 - An unreadable file throws a FormatException', () async {
    final path = write('junk.png', 'not an image'.codeUnits);

    expect(() => flattenToJpeg(path, 0), throwsA(isA<FormatException>()));
  });
}
