import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/token_print/data/image_ticket_composer.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/ports/ticket_composer.dart';

/// Illustration factice au format `art_crop` (626 × 457) : dégradé, du noir
/// au blanc, horizontal ou vertical.
Uint8List _artCrop({bool vertical = false}) {
  final image = img.Image(width: 626, height: 457);
  for (final p in image) {
    final v = vertical ? (p.y * 255 / 456).round() : (p.x * 255 / 625).round();
    p.setRgb(v, v, v);
  }
  return img.encodeJpg(image, quality: 95);
}

const _treasureRules = '{T}, Sacrifice this token: Add one mana of any color.';
final _longRules = List.filled(
  16,
  'When this creature enters, you may draw a card, then discard a card.',
).join(' ');

TokenArt _token({
  String name = 'Goblin',
  String typeLine = 'Token Creature — Goblin',
  String? power = '1',
  String? toughness = '1',
  String? oracleText,
}) => TokenArt(
  name: name,
  typeLine: typeLine,
  power: power,
  toughness: toughness,
  oracleText: oracleText,
  set: 'sld',
  number: '2421',
  artCropUrl: Uri.parse('https://cards.scryfall.io/art_crop/front/g.jpg'),
);

TokenArt _treasure() => _token(
  name: 'Treasure',
  typeLine: 'Token Artifact — Treasure',
  power: null,
  toughness: null,
  oracleText: _treasureRules,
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

/// EN-003 AC-3 (réécrit EN-002 AC-4) : ticket au format carte, 384 × 536.
void main() {
  const composer = ImageTicketComposer();
  late Uint8List art;

  setUpAll(() => art = _artCrop());

  group('EN-003 AC-3 — ticket 48 × 67 mm', () {
    final cases = {
      'no rules, P/T': _token(),
      'two lines of rules, no P/T': _treasure(),
      'very long rules': _token(oracleText: _longRules),
      'long name': _token(name: 'Eldrazi Scion Spawn Horror Warrior'),
    };
    cases.forEach((label, token) {
      test('AC-3 - always 384 × 536 with a 2-dot frame ($label)', () async {
        final t = await composer.compose(token, art);

        expect(t.width, 384);
        expect(t.height, 536);
        for (final y in [0, 1, 534, 535]) {
          expect(_blackIn(t, 0, y, 384, y + 1), 384, reason: 'row $y');
        }
        for (final x in [0, 1, 382, 383]) {
          expect(_blackIn(t, x, 0, x + 1, 536), 536, reason: 'col $x');
        }
        expect(t.isBlack(2, 268), isFalse, reason: 'inner padding');
      });
    });

    test('AC-3 - rules text under a separator line', () {
      final layout = ImageTicketComposer.layoutOf(_treasure());

      expect(
        layout.rulesLines.join(' '),
        '(T), Sacrifice this token: Add one mana of any color.',
      );
      expect(layout.rulesLines, hasLength(2));
      expect(layout.rulesSmall, isFalse);
      expect(layout.ptTop, isNull);
    });

    test('AC-3 - separator and rules are drawn', () async {
      final t = await composer.compose(_treasure(), art);
      final layout = ImageTicketComposer.layoutOf(_treasure());
      final rulesTop = layout.rulesTop!;

      expect(
        _blackIn(t, 10, rulesTop - 3, 374, rulesTop - 2),
        364,
        reason: 'separator',
      );
      expect(_blackIn(t, 10, rulesTop, 374, rulesTop + 20), greaterThan(100));
    });

    test('AC-3 - no rules: no separator, bigger art', () {
      final plain = ImageTicketComposer.layoutOf(_token());
      final ruled = ImageTicketComposer.layoutOf(_token(oracleText: 'Flying'));

      expect(plain.rulesTop, isNull);
      expect(plain.rulesLines, isEmpty);
      expect(plain.artHeight, greaterThan(ruled.artHeight));
    });

    test('AC-3 - art fills its box (no blank rows at its edges)', () async {
      for (final token in [_token(), _treasure()]) {
        final t = await composer.compose(token, art);
        final l = ImageTicketComposer.layoutOf(token);

        for (final y in [l.artTop, l.artTop + l.artHeight - 1]) {
          expect(_blackIn(t, 10, y, 60, y + 1), greaterThan(30), reason: '$y');
        }
        expect(_blackIn(t, 10, l.artTop - 2, 374, l.artTop - 1), 0);
      }
    });

    test('AC-3 - art is cropped around its centre', () async {
      // Zone plus basse que le rapport de l'illustration : haut et bas
      // rognés, le gris du milieu reste.
      final token = _token(oracleText: _longRules);
      final l = ImageTicketComposer.layoutOf(token);
      final t = await composer.compose(token, _artCrop(vertical: true));

      expect(l.artHeight, lessThan(266));
      // Dix premières rangées (la toute première, sans erreur reçue, est
      // dégénérée au tramage).
      final top = _blackIn(t, 10, l.artTop, 374, l.artTop + 10) / 3640;
      expect(top, lessThan(0.95), reason: 'pure black top cropped');
      expect(top, greaterThan(0.5));
    });

    test('AC-3 - very long rules: small font, art keeps 120 dots', () {
      final l = ImageTicketComposer.layoutOf(_token(oracleText: _longRules));

      expect(l.rulesSmall, isTrue);
      expect(l.artHeight, greaterThanOrEqualTo(120));
      expect(l.rulesLines.last, endsWith('...'));
    });

    test('AC-3 - power/toughness bottom right', () async {
      final t = await composer.compose(_token(), art);
      final l = ImageTicketComposer.layoutOf(_token());

      expect(l.ptTop, isNotNull);
      expect(_blackIn(t, 280, l.ptTop!, 374, 526), greaterThan(50));
      expect(_blackIn(t, 10, l.ptTop!, 200, 526), 0);
    });

    test('AC-3 - unreadable art is a TicketFailure', () async {
      expect(
        composer.compose(_token(), Uint8List.fromList([1, 2, 3])),
        throwsA(isA<TicketFailure>()),
      );
    });

    test('AC-3 - PNG preview decodes to the same size', () async {
      final t = await composer.compose(_token(), art);

      final png = img.decodePng(ImageTicketComposer.toPng(t))!;

      expect(png.width, t.width);
      expect(png.height, t.height);
      expect(png.getPixel(0, 0).r, 0);
      expect(png.getPixel(5, 5).r, 255);
    });
  });

  group('FT-071 AC-6 — isolate', () {
    test(
      'AC-6 - compose and png in an isolate equal the direct path',
      () async {
        final token = _treasure();

        final viaIsolate = await composer.compose(token, art);
        final direct = composer.composeSync(token, art);

        expect(viaIsolate.pixels, direct.pixels);
        expect(await composer.png(direct), ImageTicketComposer.toPng(direct));
      },
    );
  });
}
