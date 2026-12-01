import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/webp_header.dart';

import 'http_gatherer_scans_test.dart' show zenHead;

List<int> riff(String chunk, List<int> payload) => [
  ...'RIFF'.codeUnits,
  0,
  0,
  0,
  0,
  ...'WEBP'.codeUnits,
  ...chunk.codeUnits,
  0,
  0,
  0,
  0,
  ...payload,
  ...List.filled(16, 0),
];

void main() {
  group('FT-082 webpSize', () {
    test('extended VP8X: the real Gatherer image of FDN 1 (646×902)', () {
      final bytes = File('test/fixtures/gatherer/fdn-1-fr.webp')
          .readAsBytesSync()
          .sublist(0, 64);
      expect(webpSize(bytes), (646, 902));
    });

    test('lossy VP8: the real Gatherer image of ZEN 1 (200×285)', () {
      expect(webpSize(zenHead), (200, 285));
    });

    test('lossless VP8L', () {
      // 14 bits largeur − 1, 14 bits hauteur − 1 : 744 × 1039.
      const bits = 743 | 1038 << 14;
      expect(
        webpSize(
          riff('VP8L', [
            0x2f,
            bits & 0xff,
            bits >> 8 & 0xff,
            bits >> 16 & 0xff,
            bits >> 24 & 0xff,
          ]),
        ),
        (744, 1039),
      );
    });

    test('extended VP8X', () {
      // 4 octets de drapeaux, puis largeur − 1 et hauteur − 1 sur 24 bits.
      expect(
        webpSize(
          riff('VP8X', [0, 0, 0, 0, 199 & 0xff, 0, 0, 284 & 0xff, 1, 0]),
        ),
        (200, 285),
      );
    });

    test('not a WebP, or too short: null', () {
      expect(
        webpSize('<!DOCTYPE html><html lang="en"><head>'.codeUnits),
        isNull,
      );
      expect(webpSize(const [1, 2, 3]), isNull);
    });
  });
}
