import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// FT-093 : icônes d'application Forge (reprend FT-051 et EN-005).
///
/// On lit l'**en-tête PNG** pour les dimensions et l'alpha, puis on décode des
/// pixels précis de la géométrie figée (`refs/theme-forge/logo/
/// geometrie-logo.txt`) : tuile d'encre, carré papier, gouttière, centre
/// orange. Vérifier la seule taille ne prouverait rien, puisque les anciennes
/// icônes ont déjà les bonnes dimensions.
///
/// En-tête PNG : 8 octets de signature, puis `IHDR` dont les données
/// commencent à l'octet 16 (largeur, hauteur sur 4 octets big-endian), le type
/// de couleur étant à l'octet 25 (2 = RVB, 6 = RVB + alpha).

const _ink = (0x0E, 0x0D, 0x0B);
const _paper = (0xF2, 0xED, 0xE4);
const _orange = (0xFF, 0x8C, 0x1A);

({int width, int height, int colorType}) _pngHeader(Uint8List b, String what) {
  expect(b.sublist(0, 8), [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ], reason: '$what doit être un PNG');
  final data = ByteData.sublistView(b);
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    colorType: b[25],
  );
}

Uint8List _bytes(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path doit exister');
  return file.readAsBytesSync();
}

void _expectSquare(String path, int size, {bool? alpha}) {
  final h = _pngHeader(_bytes(path), path);
  expect((h.width, h.height), (size, size), reason: '$path : dimensions');
  if (alpha != null) {
    expect(
      h.colorType,
      alpha ? 6 : 2,
      reason: alpha
          ? '$path : doit garder sa transparence'
          : '$path : ne doit pas avoir de canal alpha',
    );
  }
}

img.Image _decode(Uint8List bytes, String what) {
  final decoded = img.decodePng(bytes);
  expect(decoded, isNotNull, reason: '$what doit se décoder');
  return decoded!;
}

img.Image _decodeFile(String path) => _decode(_bytes(path), path);

void _expectRgb(img.Image im, int x, int y, (int, int, int) rgb, String what) {
  final p = im.getPixel(x, y);
  expect(
    (p.r.toInt(), p.g.toInt(), p.b.toInt(), p.a.toInt()),
    (rgb.$1, rgb.$2, rgb.$3, 255),
    reason: '$what : pixel ($x, $y)',
  );
}

void _expectTransparent(img.Image im, int x, int y, String what) {
  expect(
    im.getPixel(x, y).a.toInt(),
    0,
    reason: '$what : ($x, $y) transparent',
  );
}

/// Répertoire d'un `.ico` : 6 octets d'en-tête (réservé, type 1, nombre),
/// puis 16 octets par entrée (largeur, hauteur — 0 vaut 256 —, …, taille des
/// données sur 4 octets à +8, décalage sur 4 octets à +12). Little-endian.
Map<int, Uint8List> _icoEntries(String path) {
  final b = _bytes(path);
  final data = ByteData.sublistView(b);
  expect(data.getUint16(0, Endian.little), 0, reason: '$path : en-tête ICO');
  expect(data.getUint16(2, Endian.little), 1, reason: '$path : type icône');
  final count = data.getUint16(4, Endian.little);
  final entries = <int, Uint8List>{};
  for (var i = 0; i < count; i++) {
    final at = 6 + 16 * i;
    final w = b[at] == 0 ? 256 : b[at];
    final h = b[at + 1] == 0 ? 256 : b[at + 1];
    expect(w, h, reason: '$path : entrée $i carrée');
    final size = data.getUint32(at + 8, Endian.little);
    final offset = data.getUint32(at + 12, Endian.little);
    entries[w] = Uint8List.sublistView(b, offset, offset + size);
  }
  return entries;
}

void main() {
  const macDir = 'macos/Runner/Assets.xcassets/AppIcon.appiconset';
  const iosDir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  const resDir = 'android/app/src/main/res';

  /// Densités Android : facteur appliqué aux dp.
  const densities = <String, double>{
    'mdpi': 1,
    'hdpi': 1.5,
    'xhdpi': 2,
    'xxhdpi': 3,
    'xxxhdpi': 4,
  };

  group('FT-093 AC-3 — macOS', () {
    test('AC-3 - The seven macOS icons exist at their size', () {
      for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
        _expectSquare('$macDir/app_icon_$size.png', size, alpha: true);
      }
    });

    test('AC-3 - The 1024 icon is the ink tile on the Apple grid', () {
      const path = '$macDir/app_icon_1024.png';
      final im = _decodeFile(path);
      _expectTransparent(im, 50, 50, path);
      _expectRgb(im, 150, 512, _ink, path);
      _expectRgb(im, 300, 300, _paper, path);
      _expectRgb(im, 512, 512, _orange, path);
    });

    test('AC-3 - The 16 icon follows the pixel table', () {
      const path = '$macDir/app_icon_16.png';
      final im = _decodeFile(path);
      _expectRgb(im, 2, 2, _paper, path);
      _expectRgb(im, 5, 5, _ink, path);
      _expectRgb(im, 7, 7, _orange, path);
    });
  });

  group('FT-093 AC-4 — Windows', () {
    const path = 'windows/runner/resources/app_icon.ico';

    test('AC-4 - The .ico holds exactly 16, 24, 32, 48 and 256', () {
      expect(_icoEntries(path).keys.toList()..sort(), [16, 24, 32, 48, 256]);
    });

    // (taille, premier carré, gouttière, centre) — tables de la géométrie.
    for (final (size, p, g, c) in [
      (16, 1, 5, 7),
      (24, 2, 8, 11),
      (32, 5, 11, 15),
      (48, 6, 16, 23),
      (256, 30, 86, 127),
    ]) {
      test('AC-4 - The $size entry is opaque and pixel-snapped', () {
        final bytes = _icoEntries(path)[size];
        expect(bytes, isNotNull, reason: '$path : entrée $size');
        final what = '$path [$size]';
        final h = _pngHeader(bytes!, what);
        expect(h.colorType, 2, reason: '$what : opaque, sans alpha');
        final im = _decode(bytes, what);
        _expectRgb(im, 0, 0, _ink, what);
        _expectRgb(im, p, p, _paper, what);
        _expectRgb(im, g, g, _ink, what);
        _expectRgb(im, c, c, _orange, what);
      });
    }
  });

  group('FT-093 AC-5 — iOS', () {
    test('AC-5 - Every catalogue icon exists at its size, without alpha', () {
      final catalogue = jsonDecode(
        File('$iosDir/Contents.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final images = catalogue['images']! as List;
      expect(images, isNotEmpty);

      for (final entry in images.cast<Map<String, Object?>>()) {
        final filename = entry['filename'] as String?;
        expect(filename, isNotNull, reason: 'toute entrée porte un fichier');
        final points = double.parse(
          (entry['size']! as String).split('x').first,
        );
        final scale = int.parse((entry['scale']! as String)[0]);
        _expectSquare(
          '$iosDir/$filename',
          (points * scale).round(),
          alpha: false,
        );
      }
    });

    test('AC-5 - The 1024 icon is the ink square with the Forge mark', () {
      const path = '$iosDir/Icon-App-1024x1024@1x.png';
      final im = _decodeFile(path);
      _expectRgb(im, 10, 10, _ink, path);
      _expectRgb(im, 250, 250, _paper, path);
      _expectRgb(im, 512, 512, _orange, path);
    });
  });

  group('FT-093 AC-6 — Android, lanceur classique', () {
    test('AC-6 - ic_launcher.png exists at all five densities, opaque', () {
      densities.forEach((density, factor) {
        _expectSquare(
          '$resDir/mipmap-$density/ic_launcher.png',
          (48 * factor).round(),
          alpha: false,
        );
      });
    });

    test('AC-6 - The launcher icon is the ink tile with the Forge mark', () {
      const path = '$resDir/mipmap-xxxhdpi/ic_launcher.png';
      final im = _decodeFile(path);
      _expectRgb(im, 1, 1, _ink, path);
      _expectRgb(im, 96, 96, _orange, path);
    });

    test('AC-6 - The adaptive background colour is ink', () {
      final xml = File('$resDir/values/ic_launcher_background.xml')
          .readAsStringSync();

      expect(xml, contains('name="ic_launcher_background"'));
      expect(xml.toUpperCase(), contains('#0E0D0B'));
    });
  });

  group('FT-093 AC-7 — Android, couches adaptatives', () {
    test('AC-7 - The adaptive icon still declares its three layers', () {
      final xml = File('$resDir/mipmap-anydpi-v26/ic_launcher.xml')
          .readAsStringSync();

      expect(xml, contains('<adaptive-icon'));
      expect(
        xml,
        contains(
          '<background android:drawable="@color/ic_launcher_background"',
        ),
      );
      expect(
        xml,
        contains(
          '<foreground android:drawable="@mipmap/ic_launcher_foreground"',
        ),
      );
      expect(
        xml,
        contains(
          '<monochrome android:drawable="@mipmap/ic_launcher_monochrome"',
        ),
      );
    });

    test('AC-7 - Foreground and monochrome layers are 108 dp', () {
      densities.forEach((density, factor) {
        final size = (108 * factor).round();
        _expectSquare(
          '$resDir/mipmap-$density/ic_launcher_foreground.png',
          size,
          alpha: true,
        );
        _expectSquare(
          '$resDir/mipmap-$density/ic_launcher_monochrome.png',
          size,
          alpha: true,
        );
      });
    });

    test('AC-7 - The foreground is the Forge mark on transparency', () {
      const path = '$resDir/mipmap-xxxhdpi/ic_launcher_foreground.png';
      final im = _decodeFile(path);
      _expectTransparent(im, 1, 1, path);
      _expectRgb(im, 140, 140, _paper, path);
      _expectRgb(im, 216, 216, _orange, path);
    });

    test('AC-7 - The monochrome layer has a hollow centre', () {
      const path = '$resDir/mipmap-xxxhdpi/ic_launcher_monochrome.png';
      final im = _decodeFile(path);
      _expectTransparent(im, 1, 1, path);
      expect(im.getPixel(140, 140).a.toInt(), 255, reason: '$path : carré');
      _expectTransparent(im, 216, 216, path);
    });
  });

  group('FT-093 AC-8 — web', () {
    test('AC-8 - PWA "any" icons: mark at 70 %, opaque', () {
      _expectSquare('web/icons/Icon-192.png', 192, alpha: false);
      _expectSquare('web/icons/Icon-512.png', 512, alpha: false);
      final im = _decodeFile('web/icons/Icon-512.png');
      _expectRgb(im, 1, 1, _ink, 'Icon-512');
      _expectRgb(im, 110, 110, _paper, 'Icon-512');
      _expectRgb(im, 256, 256, _orange, 'Icon-512');
    });

    test('AC-8 - Maskable icons: mark at 52 %, distinct from "any"', () {
      _expectSquare('web/icons/Icon-maskable-192.png', 192, alpha: false);
      _expectSquare('web/icons/Icon-maskable-512.png', 512, alpha: false);
      final im = _decodeFile('web/icons/Icon-maskable-512.png');
      _expectRgb(im, 110, 110, _ink, 'Icon-maskable-512');
      _expectRgb(im, 150, 150, _paper, 'Icon-maskable-512');
      _expectRgb(im, 256, 256, _orange, 'Icon-maskable-512');
    });

    test('AC-8 - favicon.png follows the Windows 32 table', () {
      _expectSquare('web/favicon.png', 32, alpha: false);
      final im = _decodeFile('web/favicon.png');
      _expectRgb(im, 5, 5, _paper, 'favicon');
      _expectRgb(im, 11, 11, _ink, 'favicon');
      _expectRgb(im, 15, 15, _orange, 'favicon');
    });
  });

  group('FT-093 AC-9 — écrans de lancement', () {
    test('AC-9 - iOS launch screen uses the LaunchBackground named colour', () {
      final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard')
          .readAsStringSync();
      expect(
        storyboard,
        contains('<color key="backgroundColor" name="LaunchBackground"/>'),
      );
      expect(storyboard, contains('<namedColor name="LaunchBackground">'));

      final colorset = jsonDecode(
        File(
          'ios/Runner/Assets.xcassets/LaunchBackground.colorset/'
          'Contents.json',
        ).readAsStringSync(),
      ) as Map<String, Object?>;
      String hex(Map<String, Object?> entry) {
        final comps =
            (entry['color']! as Map<String, Object?>)['components']!
                as Map<String, Object?>;
        return [comps['red'], comps['green'], comps['blue']]
            .map((v) => (v! as String).replaceFirst('0x', '').toUpperCase())
            .join();
      }

      final colors = (colorset['colors']! as List).cast<Map<String, Object?>>();
      final light = colors.firstWhere((c) => c['appearances'] == null);
      final dark = colors.firstWhere(
        (c) => jsonEncode(c['appearances']).contains('"dark"'),
      );
      expect(hex(light), 'E9E3D8');
      expect(hex(dark), '0E0D0B');
    });

    test('AC-9 - Android launch background follows the system theme', () {
      for (final dir in ['drawable', 'drawable-v21']) {
        expect(
          File('$resDir/$dir/launch_background.xml').readAsStringSync(),
          contains('@color/launch_background'),
          reason: '$dir/launch_background.xml',
        );
      }
      expect(
        File('$resDir/values/colors.xml').readAsStringSync().toUpperCase(),
        contains('<COLOR NAME="LAUNCH_BACKGROUND">#E9E3D8</COLOR>'),
      );
      expect(
        File('$resDir/values-night/colors.xml')
            .readAsStringSync()
            .toUpperCase(),
        contains('<COLOR NAME="LAUNCH_BACKGROUND">#0E0D0B</COLOR>'),
      );
    });
  });
}
