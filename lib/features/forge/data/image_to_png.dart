import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// EN-007 : le cache d'images nomme ses fichiers `.png` et la suite du
/// pipeline (upscale, mélange, PDF) lit du PNG. Les sources des nouveaux jeux
/// servent aussi du JPEG et du WebP, parfois sans extension dans l'URL : on
/// les reconnaît à leur signature.

/// Vrai pour un JPEG ou un WebP. Un PNG, ou des octets qu'on ne reconnaît
/// pas, sont écrits tels quels.
bool needsPngConversion(List<int> b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
    return true;
  }
  return b.length >= 12 &&
      b[0] == 0x52 && // RIFF
      b[1] == 0x49 &&
      b[2] == 0x46 &&
      b[3] == 0x46 &&
      b[8] == 0x57 && // WEBP
      b[9] == 0x45 &&
      b[10] == 0x42 &&
      b[11] == 0x50;
}

/// Les octets d'un JPEG ou d'un WebP réencodés en PNG ; `null` si l'image
/// est illisible.
List<int>? decodeToPng(List<int> bytes) {
  try {
    final image = img.decodeImage(Uint8List.fromList(bytes));
    return image == null ? null : img.encodePng(image);
  } on Object {
    return null;
  }
}
