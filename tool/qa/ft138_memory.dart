// FT-138 : mémoire et durée de la coupe d'une image MPC de 14 Mpx, en Dart
// compilé (`dart compile exe`), hors de l'app. Aucune requête.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/mpc/mpc_image_store.dart';

void main(List<String> args) {
  final file = File(args.first);
  if (args.length > 1) {
    // Bruit doux : le PNG pèse à peu près ce que pèsent les vrais.
    final random = Random(1);
    final image = img.Image(width: 3288, height: 4488, numChannels: 4);
    for (final p in image) {
      final n = random.nextInt(12);
      p.setRgba(p.x ~/ 16 + n, p.y ~/ 20 + n, 90 + n, 255);
    }
    file.writeAsBytesSync(img.encodePng(image, level: 4));
    return;
  }
  int mb(int bytes) => bytes ~/ (1 << 20);
  final Uint8List bytes = file.readAsBytesSync();
  final before = ProcessInfo.currentRss;
  for (var i = 1; i <= 3; i++) {
    final watch = Stopwatch()..start();
    final out = cutMpcImage(bytes, quality: 95)!;
    stdout.writeln(
      'image $i : PNG ${mb(bytes.length)} Mo, JPEG ${mb(out.length)} Mo, '
      '${watch.elapsedMilliseconds} ms, avant ${mb(before)} Mo, '
      'pic ${mb(ProcessInfo.maxRss)} Mo',
    );
  }
}
