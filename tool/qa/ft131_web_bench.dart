// FT-131 AC-9 : temps du PDF côté web, compilé en JS optimisé comme le site
// (`dart compile js -O2`), joué dans Chrome. Hors suite. Le cœur PDF tourne
// sur le fil principal, une image à la fois, comme `WebPdfWriter`. La page
// et les images d'essai (`raw/*.png`) sont servies par le même serveur
// local ; le résultat s'affiche dans le titre de la page et la console.
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:proxyforge/features/forge/data/pdf/jpeg_flattener.dart';
import 'package:proxyforge/features/forge/data/pdf/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';

import 'ft131_cards.dart';

Future<void> main() async {
  final files = <String, Uint8List>{};
  for (final (f, _) in cards) {
    files[f] = (await http.get(
      Uri.parse('raw/${Uri.encodeComponent('$f.png')}'),
    )).bodyBytes;
  }
  final plan = sheet([for (final (f, _) in cards) f]);
  final runs = <int>[];
  for (var i = 0; i < 3; i++) {
    final w = Stopwatch()..start();
    await writePdfDocument(
      plan: plan,
      add: (_) {},
      concurrency: 1,
      flatten:
          (
            String path,
            double bleed, {
            int quality = 92,
            ColorCorrection color = ColorCorrection.neutral,
          }) async {
            // Pas de retour à l'interface : la page peut être en arrière-plan, où
            // Chrome ralentit les minuteries ; on mesure le calcul seul.
            return flattenBytes(
              files[path]!,
              bleed,
              quality: quality,
              color: color,
            );
          },
    );
    runs.add(w.elapsedMilliseconds);
  }
  runs.sort();
  // ignore: avoid_print
  print('FT131 web après : ${runs[1]} ms (passages $runs)');
}
