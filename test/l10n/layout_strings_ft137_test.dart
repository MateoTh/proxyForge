import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/layout_check.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';

/// FT-137 L2 (AC-21) : les textes de la liste et de l'éditeur, en français
/// au caractère près de la maquette et en anglais.
void main() {
  const fr = AppStringsFr();
  const en = AppStringsEn();

  test('liste (ED1, ED11, ED9)', () {
    expect(fr.layoutRowLabel, 'Disposition');
    expect(en.layoutRowLabel, 'Layout');
    expect(fr.myLayoutsLegend, 'Mes dispositions');
    expect(en.myLayoutsLegend, 'My layouts');
    expect(fr.newLayoutRow, 'Nouvelle disposition…');
    expect(en.newLayoutRow, 'New layout…');
    expect(
      fr.layoutSummary(PaperSize.a4, PageOrientation.portrait, '3 × 3', 9),
      'A4 portrait · 3 × 3 · 9 cartes',
    );
    expect(
      en.layoutSummary(PaperSize.a4, PageOrientation.landscape, '4 × 2', 8),
      'A4 landscape · 4 × 2 · 8 cards',
    );
    expect(
      fr.layoutSummary(PaperSize.letter, PageOrientation.portrait, '1 × 1', 1),
      'Letter portrait · 1 × 1 · 1 carte',
    );
    expect(fr.layoutForPaper(PaperSize.a4), 'pour A4');
    expect(en.layoutForPaper(PaperSize.a3), 'for A3');
    expect(fr.layoutTooLarge('Yu-Gi-Oh!'), 'trop grande pour Yu-Gi-Oh!');
    expect(en.layoutTooLarge('Yu-Gi-Oh!'), 'too large for Yu-Gi-Oh!');
    expect(fr.layoutDuplicateToEdit, 'Dupliquer pour modifier');
    expect(en.layoutDuplicateToEdit, 'Duplicate to edit');
    expect(
      fr.layoutMobileNote,
      'Créer ou modifier une disposition : sur ordinateur, dans proxyforge '
      'Desktop ou sur le web.',
    );
    expect(fr.layoutCopyName('Massicot'), 'Massicot — copie');
    expect(en.layoutCopyName('Paper trimmer'), 'Paper trimmer — copy');
  });

  test('création (ED2)', () {
    expect(fr.newLayoutTitle, 'Nouvelle disposition');
    expect(fr.layoutOriginLabel, 'Partir d’une copie de');
    expect(fr.layoutPaperChosen, 'celui choisi dans Impression');
    expect(
      fr.layoutPaperNote,
      'La disposition est créée pour ce papier et le garde. L’origine '
      'n’est pas modifiée.',
    );
    expect(fr.layoutCreateAndEdit, 'Créer et modifier');
    expect(en.layoutCreateAndEdit, 'Create and edit');
  });

  test('éditeur (ED3, ED4, ED7)', () {
    expect(fr.layoutCopyOf('Massicot'), 'copie de Massicot');
    expect(
      fr.gridLegend(PaperSize.a4, PageOrientation.portrait, 195, 270),
      'A4 portrait · grille 195 × 270 mm, fond perdu compris',
    );
    expect(
      fr.gridLegend(PaperSize.a4, PageOrientation.landscape, 257.75, 179.25),
      'A4 paysage · grille 257,75 × 179,25 mm, fond perdu compris',
    );
    expect(
      en.gridLegend(PaperSize.a4, PageOrientation.portrait, 195, 270),
      'A4 portrait · grid 195 × 270 mm, bleed included',
    );
    expect(fr.cardsPerSheet(9), '9 cartes par planche');
    expect(fr.cardsPerSheet(1), '1 carte par planche');
    expect(en.cardsPerSheet(8), '8 cards per sheet');
    expect(
      fr.cardsReminder(63, 88, Bleed.mm1),
      'Cartes de 63 × 88 mm. Fond perdu : 1 mm, réglé dans Impression.',
    );
    expect(
      en.cardsReminder(63, 88, Bleed.mm1),
      '63 × 88 mm cards. Bleed: 1 mm, set in Print.',
    );
    expect(fr.signedMm(0.15), '+0,15 mm');
    expect(fr.signedMm(-0.05), '−0,05 mm');
    expect(fr.signedMm(0), '0 mm');
    expect(en.signedMm(4), '+4 mm');
    expect(fr.gapMm(1.25), '1,25 mm');
    expect(fr.parseMm('1,25'), 1.25);
    expect(fr.parseMm(' −0,05 mm'), -0.05);
    expect(fr.parseMm('+4'), 4);
    expect(en.parseMm('2.5mm'), 2.5);
    expect(fr.parseMm('abc'), isNull);
    expect(fr.emptySlotsSummary([9]), '1 vide : n° 9');
    expect(fr.emptySlotsSummary([3, 9]), '2 vides : n° 3, 9');
    expect(en.emptySlotsSummary([9]), '1 empty: no. 9');
    expect(en.emptySlotsSummary([3, 9]), '2 empty: nos. 3, 9');
    expect(fr.emptySlot, 'vide');
    expect(en.emptySlot, 'empty');
    expect(
      fr.keyboardNote,
      'Au clavier, au 0,05 mm près ; − et + par pas de 0,5 mm.',
    );
    expect(fr.layoutFixOverflow, 'Corrigez le dépassement pour enregistrer.');
    expect(fr.layoutNameEmpty, 'Donnez un nom à la disposition.');
    expect(fr.layoutNameTaken, 'Ce nom est déjà pris.');
  });

  test('dépassements (ED5, ED5b, ED7b)', () {
    expect(
      fr.sheetOverflow(const Overflow(left: 25, right: 25)),
      'La grille dépasse de la feuille : 25 mm à gauche, 25 mm à droite.',
    );
    expect(
      en.sheetOverflow(const Overflow(left: 25, right: 25)),
      'The grid runs off the sheet: 25 mm on the left, 25 mm on the right.',
    );
    expect(
      fr.printableOverflow(const Overflow(right: 1.5)),
      'La grille dépasse de la zone imprimable : 1,5 mm à droite.',
    );
    expect(
      fr.marksOverflow(const Overflow(left: 2, right: 2)),
      'La grille sort de la zone des repères : 2 mm à gauche, 2 mm à droite.',
    );
    expect(
      fr.sheetOverflow(const Overflow(top: 3, bottom: 0.5)),
      'La grille dépasse de la feuille : 3 mm en haut, 0,5 mm en bas.',
    );
  });

  test('supprimer, abandonner, Silhouette (ED6b, ED6c, H1, H3, ED12)', () {
    expect(fr.deleteLayoutTitle, 'Supprimer cette disposition ?');
    expect(
      fr.deleteCurrentLayoutBody('Massicot sans le coin', 'Massicot'),
      '« Massicot sans le coin » est la disposition en cours. Après la '
      'suppression, l’impression revient à Massicot.',
    );
    expect(
      fr.layoutDeleted('Silhouette serrée'),
      '« Silhouette serrée » supprimée',
    );
    expect(en.layoutDeleted('Tight'), '“Tight” deleted');
    expect(fr.discardTitle, 'Abandonner les modifications ?');
    expect(
      fr.discardBody('Massicot sans le coin'),
      'Les modifications de « Massicot sans le coin » ne sont pas '
      'enregistrées.',
    );
    expect(fr.keepEditing, 'Continuer');
    expect(fr.discardChanges, 'Abandonner');
    expect(fr.silhouetteMarksLegend, 'Repères Silhouette');
    expect(
      fr.silhouetteMarksNote,
      'Repères fixes : les cartes restent dans leur zone.',
    );
    expect(
      fr.cutFileOnlyA4,
      'Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm.',
    );
    expect(
      fr.calibrationOffsetNote,
      'Sur la feuille imprimée seulement : le fichier de coupe garde la '
      'grille centrée.',
    );
  });

  test('anglais : libellés de la colonne plus courts que 26 caractères', () {
    for (final label in [
      en.gapXLabel,
      en.gapYLabel,
      en.offsetLegend,
      en.emptySlotsLabel,
      en.orientationLabel,
    ]) {
      expect(label.length, lessThanOrEqualTo(26), reason: label);
    }
  });
}
