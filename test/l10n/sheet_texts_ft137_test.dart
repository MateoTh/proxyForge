import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/l10n/en/sheet_texts_en.dart';
import 'package:proxyforge/l10n/fr/sheet_texts_fr.dart';

/// FT-137 (P1) : sous une planche Silhouette perso, le texte imprimé nomme
/// sa disposition et non le gabarit SCM.
void main() {
  test('P1 - français', () {
    expect(
      const SheetTextsFr().silhouetteCutFile('Serrée', 'feuille 1', ''),
      'Fichier de coupe « Serrée » · feuille 1',
    );
  });

  test('P1 - anglais', () {
    expect(
      const SheetTextsEn().silhouetteCutFile('Tight', 'sheet 1', ''),
      'Cut file “Tight” · sheet 1',
    );
  });
}
