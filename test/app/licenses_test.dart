import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/licenses.dart';

void main() {
  test('AC-3 - proxyforge licenses register AGPL, BSD and the NOTICE', () async {
    final requested = <String>[];
    Future<String> load(String path) async {
      requested.add(path);
      return 'TEXTE de $path';
    }

    final entries = await proxyforgeLicenses(load).toList();

    // Une entrée par composant tiers embarqué.
    expect(entries, hasLength(3));
    final packages = entries.map((e) => e.packages.toList()).toList();
    expect(packages, [
      ['upscayl-bin (AGPL-3.0)'],
      ['Real-ESRGAN models (BSD-3-Clause)'],
      ['proxyforge'],
    ]);

    // Chaque licence porte du texte (chargé depuis les assets).
    for (final e in entries) {
      expect(e.paragraphs.toList(), isNotEmpty);
    }

    // Les textes viennent bien des assets embarqués (AC-4).
    expect(requested, [
      'assets/licenses/upscayl-bin-AGPL-3.0.txt',
      'assets/licenses/Real-ESRGAN-models-BSD-3.txt',
      'assets/licenses/NOTICE.txt',
    ]);
  });

  test('AC-3 - each entry is a real LicenseEntry', () async {
    final entries = await proxyforgeLicenses((_) async => 'x').toList();
    expect(entries.every((e) => e is LicenseEntry), isTrue);
  });
}
