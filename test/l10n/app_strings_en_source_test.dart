import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'copy_scan.dart';

/// FT-130 AC-6 : la version anglaise ne contient aucun texte français.
/// (La complétude, elle, est vérifiée par le compilateur : `AppStringsEn`
/// implémente l'interface abstraite `AppStrings`.)
void main() {
  test('FT-130 AC-6 the English sources have no French text', () {
    final sources = [
      File('lib/l10n/app_strings_en.dart'),
      ...Directory('lib/l10n/en').listSync().whereType<File>(),
    ];
    final french = {
      for (final f in sources)
        if (frenchLiterals(f.readAsStringSync())
                .where((s) => !englishAllowed.any(s.contains))
                .toList()
            case final found when found.isNotEmpty)
          f.path: found,
    };
    expect(french, isEmpty);
  });

  test('FT-130 AC-6 the scan sees French when there is some', () {
    expect(frenchLiterals("const a = 'Réglages';"), ['Réglages']);
    expect(frenchLiterals("const a = 'Ouvrir le dossier';"), [
      'Ouvrir le dossier',
    ]);
    expect(frenchLiterals("const a = 'Open the folder';"), isEmpty);
    expect(frenchLiterals("// 'Réglages' dans un commentaire"), isEmpty);
  });
}
