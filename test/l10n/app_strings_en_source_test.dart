import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'copy_scan.dart';

/// FT-129 AC-6 : la version anglaise ne contient aucun texte français.
/// (La complétude, elle, est vérifiée par le compilateur : `AppStringsEn`
/// implémente l'interface abstraite `AppStrings`.)
void main() {
  test('FT-129 AC-6 app_strings_en.dart has no French text', () {
    final source = File('lib/l10n/app_strings_en.dart').readAsStringSync();
    final french = frenchLiterals(source)
        .where((s) => !englishAllowed.any(s.contains))
        .toList();
    expect(french, isEmpty);
  });

  test('FT-129 AC-6 the scan sees French when there is some', () {
    expect(frenchLiterals("const a = 'Réglages';"), ['Réglages']);
    expect(frenchLiterals("const a = 'Ouvrir le dossier';"), [
      'Ouvrir le dossier',
    ]);
    expect(frenchLiterals("const a = 'Open the folder';"), isEmpty);
    expect(frenchLiterals("// 'Réglages' dans un commentaire"), isEmpty);
  });
}
