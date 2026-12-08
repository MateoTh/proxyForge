import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// FT-051 : icônes d'application mobiles. On lit l'**en-tête PNG** pour les
/// dimensions (taille exacte attendue par la plateforme), et on décode
/// quelques pixels pour vérifier que c'est bien **notre** logo : les icônes
/// Flutter par défaut ont les mêmes dimensions.
///
/// En-tête PNG : 8 octets de signature, puis le chunk `IHDR` dont les données
/// commencent à l'octet 16 (largeur, hauteur en big-endian sur 4 octets), le
/// type de couleur étant à l'octet 25.
({int width, int height, int colorType}) _png(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path doit exister');
  final b = file.readAsBytesSync();
  expect(b.sublist(0, 8), [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ], reason: '$path doit être un PNG');
  final data = ByteData.sublistView(Uint8List.fromList(b));
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    colorType: b[25],
  );
}

void _expectSquare(String path, int size) {
  final png = _png(path);
  expect(png.width, size, reason: '$path : largeur');
  expect(png.height, size, reason: '$path : hauteur');
}

/// Violet d'accent de l'app (`ForgeColors.pr`, FT-038).
const _violet = (r: 0x7C, g: 0x5C, b: 0xF0);

img.Image _decode(String path) {
  final decoded = img.decodePng(File(path).readAsBytesSync());
  expect(decoded, isNotNull, reason: '$path doit se décoder');
  return decoded!;
}

/// Le logo est-il là ? Un coin porte le fond (violet plein, ou transparent
/// pour les couches adaptatives) et le centre porte la carte blanche — le
/// repère 64×64 n'a **pas** de cellule centrale.
void _expectLogo(
  String path, {
  required bool opaqueBackground,
  double logoScale = 0.70,
}) {
  final im = _decode(path);
  final corner = im.getPixel(1, 1);
  if (opaqueBackground) {
    expect(
      (corner.r.toInt(), corner.g.toInt(), corner.b.toInt()),
      (_violet.r, _violet.g, _violet.b),
      reason: '$path : le fond doit être le violet de l’app',
    );
  } else {
    expect(
      corner.a,
      0,
      reason: '$path : la couche adaptative doit être transparente au bord',
    );
  }
  final centre = im.getPixel(im.width ~/ 2, im.height ~/ 2);
  expect(
    (centre.r.toInt(), centre.g.toInt(), centre.b.toInt(), centre.a.toInt()),
    (255, 255, 255, 255),
    reason: '$path : la cellule centrale est vide, donc la carte blanche',
  );
  // Une cellule violette (la case haut-gauche de la grille) prouve que c'est
  // bien le logo et pas un carré blanc. Repère 64×64, cellule 14..23 × 12,5..24,5.
  final off = (1 - logoScale) / 2 * im.width;
  final k = logoScale * im.width / 64;
  final cell = im.getPixel((off + 18.5 * k).round(), (off + 18.5 * k).round());
  if (opaqueBackground) {
    expect(
      (cell.r.toInt(), cell.g.toInt(), cell.b.toInt()),
      (_violet.r, _violet.g, _violet.b),
      reason: '$path : les cellules de la grille sont violettes',
    );
  } else {
    expect(
      cell.a,
      0,
      reason: '$path : les cellules sont évidées sur une couche adaptative',
    );
  }
}

void main() {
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

  group('FT-051 AC-2 — iOS', () {
    test('AC-2 - Every icon declared by the catalogue exists at its size', () {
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
        _expectSquare('$iosDir/$filename', (points * scale).round());
      }
    });

    test('AC-2 - The large iOS icon carries the proxyforge logo', () {
      _expectLogo('$iosDir/Icon-App-1024x1024@1x.png', opaqueBackground: true);
    });

    test('AC-2 - The 1024 icon has no alpha channel (App Store)', () {
      // Types de couleur PNG : 2 = RVB, 6 = RVB + alpha.
      expect(_png('$iosDir/Icon-App-1024x1024@1x.png').colorType, 2);
    });
  });

  group('FT-051 AC-3 — Android, lanceur classique', () {
    test('AC-3 - ic_launcher.png exists at all five densities', () {
      densities.forEach((density, factor) {
        _expectSquare(
          '$resDir/mipmap-$density/ic_launcher.png',
          (48 * factor).round(),
        );
      });
    });

    test('AC-3 - The launcher icon carries the logo on the violet tile', () {
      _expectLogo(
        '$resDir/mipmap-xxxhdpi/ic_launcher.png',
        opaqueBackground: true,
      );
    });
  });

  group('FT-051 AC-4/AC-5 — Android, icône adaptative', () {
    test('AC-4 - The adaptive icon declares its three layers', () {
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

    test('AC-4 - Foreground and monochrome layers are 108 dp', () {
      densities.forEach((density, factor) {
        final size = (108 * factor).round();
        _expectSquare(
          '$resDir/mipmap-$density/ic_launcher_foreground.png',
          size,
        );
        _expectSquare(
          '$resDir/mipmap-$density/ic_launcher_monochrome.png',
          size,
        );
      });
    });

    test('AC-4 - The foreground layer is the logo on transparency', () {
      _expectLogo(
        '$resDir/mipmap-xxxhdpi/ic_launcher_foreground.png',
        opaqueBackground: false,
        logoScale: 0.55,
      );
    });

    test('AC-5 - The background colour is the app accent', () {
      final xml = File('$resDir/values/ic_launcher_background.xml')
          .readAsStringSync();

      expect(xml, contains('name="ic_launcher_background"'));
      expect(xml.toUpperCase(), contains('#7C5CF0'));
    });
  });

  group('EN-005 AC-1 — web', () {
    test('AC-1 - Web icons are the app logo at their size', () {
      for (final (path, size) in [
        ('web/icons/Icon-192.png', 192),
        ('web/icons/Icon-512.png', 512),
      ]) {
        _expectSquare(path, size);
        _expectLogo(path, opaqueBackground: true);
      }
      for (final (path, size) in [
        ('web/icons/Icon-maskable-192.png', 192),
        ('web/icons/Icon-maskable-512.png', 512),
      ]) {
        _expectSquare(path, size);
        final corner = _decode(path).getPixel(1, 1);
        expect(
          (corner.r.toInt(), corner.g.toInt(), corner.b.toInt()),
          (_violet.r, _violet.g, _violet.b),
          reason: '$path : le fond doit être le violet de l’app',
        );
      }
    });
  });
}
