import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/token_print/data/image_ticket_composer.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/ports/ticket_composer.dart';

/// Illustration factice au format `art_crop` (626 × 457) : dégradé
/// horizontal, du noir au blanc.
Uint8List _artCrop() {
  final image = img.Image(width: 626, height: 457);
  for (final p in image) {
    final v = (p.x * 255 / 625).round();
    p.setRgb(v, v, v);
  }
  return img.encodeJpg(image);
}

TokenArt _token({
  String name = 'Goblin',
  String typeLine = 'Token Creature — Goblin',
  String? power = '1',
  String? toughness = '1',
}) => TokenArt(
  name: name,
  typeLine: typeLine,
  power: power,
  toughness: toughness,
  set: 'sld',
  number: '2421',
  artCropUrl: Uri.parse('https://cards.scryfall.io/art_crop/front/g.jpg'),
);

int _blackIn(MonoBitmap b, int x0, int y0, int x1, int y1) {
  var n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      if (b.isBlack(x, y)) n++;
    }
  }
  return n;
}

/// EN-002 AC-4 : composition du ticket mini-carte.
void main() {
  const composer = ImageTicketComposer();
  late Uint8List art;

  setUpAll(() => art = _artCrop());

  group('EN-002 AC-4 — ticket', () {
    test('AC-4 - 384 dots wide with a 2-dot black frame', () async {
      final t = await composer.compose(_token(), art);

      expect(t.width, 384);
      expect(t.height, greaterThan(300));
      for (final y in [0, 1, t.height - 2, t.height - 1]) {
        expect(_blackIn(t, 0, y, 384, y + 1), 384, reason: 'row $y');
      }
      for (final x in [0, 1, 382, 383]) {
        expect(_blackIn(t, x, 0, x + 1, t.height), t.height, reason: 'col $x');
      }
      expect(t.isBlack(2, t.height ~/ 2), isFalse, reason: 'inner padding');
    });

    test('AC-4 - dithered art spans the inner width, ratio kept', () async {
      final t = await composer.compose(_token(), art);
      final artTop = ImageTicketComposer.artTop(nameLarge: true);
      const artHeight = 266; // 364 × 457 / 626
      final midY = artTop + artHeight ~/ 2;

      // Dégradé : à gauche presque tout noir, à droite presque rien.
      expect(_blackIn(t, 10, midY, 40, midY + 20), greaterThan(500));
      expect(_blackIn(t, 344, midY, 374, midY + 20), lessThan(100));
      // Rapport conservé : sous l'illustration, la marge est blanche.
      expect(
        _blackIn(t, 10, artTop + artHeight + 1, 374, artTop + artHeight + 5),
        0,
      );
    });

    test(
      'AC-4 - power/toughness bottom right, absent → shorter ticket',
      () async {
        final withPt = await composer.compose(_token(), art);
        final withoutPt = await composer.compose(
          _token(
            power: null,
            toughness: null,
            typeLine: 'Token Artifact — Treasure',
          ),
          art,
        );

        expect(withPt.height - withoutPt.height, greaterThan(40));
        final y0 = withPt.height - 60;
        final y1 = withPt.height - 10;
        expect(_blackIn(withPt, 280, y0, 374, y1), greaterThan(50));
        expect(_blackIn(withPt, 10, y0, 200, y1), 0);
      },
    );

    test('AC-4 - long name falls back to the small font', () async {
      final short = await composer.compose(_token(), art);
      final long = await composer.compose(
        _token(name: 'Eldrazi Scion Spawn Horror Warrior'),
        art,
      );

      expect(short.height - long.height, greaterThan(15));
    });

    test('AC-4 - unreadable art is a TicketFailure', () async {
      expect(
        composer.compose(_token(), Uint8List.fromList([1, 2, 3])),
        throwsA(isA<TicketFailure>()),
      );
    });

    test('AC-4 - PNG preview decodes to the same size', () async {
      final t = await composer.compose(_token(), art);

      final png = img.decodePng(ImageTicketComposer.toPng(t))!;

      expect(png.width, t.width);
      expect(png.height, t.height);
      expect(png.getPixel(0, 0).r, 0);
      expect(png.getPixel(5, 5).r, 255);
    });
  });
}
