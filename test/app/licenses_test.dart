import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/licenses.dart';

void main() {
  test(
    'AC-3 - proxyforge licenses register AGPL, BSD and the NOTICE',
    () async {
      final requested = <String>[];
      Future<String> load(String path) async {
        requested.add(path);
        return 'TEXTE de $path';
      }

      final entries = await proxyforgeLicenses(load).toList();

      // Une entrée par composant tiers embarqué (FT-091 : + 3 polices OFL ;
      // FT-137 : + le gabarit de coupe de Silhouette Card Maker).
      expect(entries, hasLength(7));
      final packages = entries.map((e) => e.packages.toList()).toList();
      expect(packages, [
        ['upscayl-bin (AGPL-3.0)'],
        ['Real-ESRGAN models (BSD-3-Clause)'],
        ['Silhouette Card Maker (MIT)'],
        ['proxyforge'],
        ['Archivo (OFL-1.1)'],
        ['Martian Mono (OFL-1.1)'],
        ['Big Shoulders Display (OFL-1.1)'],
      ]);

      // Chaque licence porte du texte (chargé depuis les assets).
      for (final e in entries) {
        expect(e.paragraphs.toList(), isNotEmpty);
      }

      // Les textes viennent bien des assets embarqués (AC-4).
      expect(requested, [
        'assets/licenses/upscayl-bin-AGPL-3.0.txt',
        'assets/licenses/Real-ESRGAN-models-BSD-3.txt',
        'assets/licenses/silhouette-card-maker-MIT.txt',
        'assets/licenses/NOTICE.txt',
        'assets/fonts/OFL-Archivo.txt',
        'assets/fonts/OFL-MartianMono.txt',
        'assets/fonts/OFL-BigShoulders.txt',
      ]);
    },
  );
}
