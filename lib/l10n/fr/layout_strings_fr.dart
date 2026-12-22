// FT-137 L2 : le français de la liste et de l'éditeur des dispositions, au
// caractère près de la maquette `refs/editeur-dispositions` (H1 à H4 : spec).
import '../../features/forge/domain/models/layout_check.dart';
import '../../features/forge/domain/models/print_settings.dart';
import '../../features/forge/domain/models/print_plan.dart';
import '../layout_strings.dart';
import '../layout_numbers.dart';

mixin LayoutStringsFr implements LayoutStrings {
  @override
  String get layoutRowLabel => 'Disposition';
  @override
  String get myLayoutsLegend => 'Mes dispositions';
  @override
  String get newLayoutRow => 'Nouvelle disposition…';

  String _orientation(PageOrientation o) =>
      o == PageOrientation.portrait ? 'portrait' : 'paysage';

  @override
  String layoutSummary(
    PaperSize paper,
    PageOrientation orientation,
    String shape,
    int cards,
  ) =>
      '${paper.label} ${_orientation(orientation)} · $shape · $cards '
      '${cards > 1 ? 'cartes' : 'carte'}';
  @override
  String layoutForPaper(PaperSize paper) => 'pour ${paper.label}';
  @override
  String layoutTooLarge(String game) => 'trop grande pour $game';
  @override
  String get layoutEditTooltip => 'Modifier';
  @override
  String get layoutDuplicateTooltip => 'Dupliquer';
  @override
  String get layoutDeleteTooltip => 'Supprimer';
  @override
  String get layoutDuplicateToEdit => 'Dupliquer pour modifier';
  @override
  String get layoutMobileNote =>
      'Créer ou modifier une disposition : sur ordinateur, dans proxyforge '
      'Desktop ou sur le web.';
  @override
  String layoutCopyName(String origin) => '$origin — copie';

  @override
  String get newLayoutTitle => 'Nouvelle disposition';
  @override
  String get layoutNameLabel => 'Nom';
  @override
  String get layoutOriginLabel => 'Partir d’une copie de';
  @override
  String get layoutPaperLabel => 'Papier';
  @override
  String get layoutPaperChosen => 'celui choisi dans Impression';
  @override
  String get layoutPaperNote =>
      'La disposition est créée pour ce papier et le garde. L’origine '
      'n’est pas modifiée.';
  @override
  String get layoutCancel => 'Annuler';
  @override
  String get layoutCreateAndEdit => 'Créer et modifier';

  @override
  String get layoutBackTooltip => 'Retour aux Réglages';
  @override
  String get layoutNameField => 'Nom de la disposition';
  @override
  String layoutCopyOf(String origin) => 'copie de $origin';
  @override
  String get layoutDuplicate => 'Dupliquer';
  @override
  String get layoutDelete => 'Supprimer';
  @override
  String get emptySlot => 'vide';
  @override
  String slotLabel(int number) => 'Emplacement $number';
  @override
  String gridLegend(
    PaperSize paper,
    PageOrientation orientation,
    double width,
    double height,
  ) =>
      '${paper.label} ${_orientation(orientation)} · grille '
      '${decimalFr(width)} × ${decimalFr(height)} mm, fond perdu compris';

  @override
  String cardsPerSheet(int cards) =>
      '$cards ${cards > 1 ? 'cartes' : 'carte'} par planche';
  @override
  String cardsReminder(double width, double height, Bleed bleed) =>
      'Cartes de ${decimalFr(width)} × ${decimalFr(height)} mm. Fond '
      'perdu : ${decimalFr(bleed.mm)} mm, réglé dans Impression.';
  @override
  String get orientationLabel => 'Orientation';
  @override
  String orientationValue(PageOrientation orientation) =>
      orientation == PageOrientation.portrait ? 'Portrait' : 'Paysage';
  @override
  String get columnsLabel => 'Colonnes';
  @override
  String get rowsLabel => 'Lignes';
  @override
  String get gapXLabel => 'Écart entre les colonnes';
  @override
  String get gapYLabel => 'Écart entre les lignes';
  @override
  String get offsetLegend => 'Décalage de la grille';
  @override
  String get offsetXLabel => 'Horizontal';
  @override
  String get offsetYLabel => 'Vertical';
  @override
  String get gridCentred => 'Centrée sur la feuille.';
  @override
  String get recentre => 'Recentrer';
  @override
  String get keyboardNote =>
      'Au clavier, au 0,05 mm près ; − et + par pas de 0,5 mm.';
  @override
  String signedMm(double mm) => '${signFor(mm)}${decimalFr(mm.abs())} mm';
  @override
  String gapMm(double mm) => '${decimalFr(mm)} mm';
  @override
  double? parseMm(String text) => parseDecimal(text);
  @override
  String get emptySlotsLabel => 'Emplacements vides';
  @override
  String get emptySlotsNone => 'Aucun';
  @override
  String emptySlotsSummary(List<int> numbers) => numbers.length == 1
      ? '1 vide : n° ${numbers.single}'
      : '${numbers.length} vides : n° ${numbers.join(', ')}';
  @override
  String get fillAll => 'Tout remplir';
  @override
  String get emptySlotsHint =>
      'Cliquez un emplacement sur la feuille pour le laisser vide.';

  @override
  String get layoutSaved => 'Enregistrée';
  @override
  String get layoutUnsaved => 'Modifications non enregistrées';
  @override
  String get layoutFixOverflow => 'Corrigez le dépassement pour enregistrer.';
  @override
  String get layoutSave => 'Enregistrer';
  @override
  String get layoutNameEmpty => 'Donnez un nom à la disposition.';
  @override
  String get layoutNameTaken => 'Ce nom est déjà pris.';

  String _sides(Overflow o) => [
    if (o.left > 0) '${decimalFr(o.left)} mm à gauche',
    if (o.right > 0) '${decimalFr(o.right)} mm à droite',
    if (o.top > 0) '${decimalFr(o.top)} mm en haut',
    if (o.bottom > 0) '${decimalFr(o.bottom)} mm en bas',
  ].join(', ');

  @override
  String sheetOverflow(Overflow overflow) =>
      'La grille dépasse de la feuille : ${_sides(overflow)}.';
  @override
  String get sheetOverflowAdvice =>
      'Réduisez les colonnes, les écarts ou le décalage, ou changez '
      'd’orientation.';
  @override
  String printableOverflow(Overflow overflow) =>
      'La grille dépasse de la zone imprimable : ${_sides(overflow)}.';
  @override
  String get printableOverflowAdvice =>
      'L’imprimante peut rogner ces bords. Vous pouvez enregistrer quand '
      'même.';
  @override
  String marksOverflow(Overflow overflow) =>
      'La grille sort de la zone des repères : ${_sides(overflow)}.';

  @override
  String get deleteLayoutTitle => 'Supprimer cette disposition ?';
  @override
  String deleteCurrentLayoutBody(String name, String fallback) =>
      '« $name » est la disposition en cours. Après la suppression, '
      'l’impression revient à $fallback.';
  @override
  String layoutDeleted(String name) => '« $name » supprimée';
  @override
  String get discardTitle => 'Abandonner les modifications ?';
  @override
  String discardBody(String name) =>
      'Les modifications de « $name » ne sont pas enregistrées.';
  @override
  String get keepEditing => 'Continuer';
  @override
  String get discardChanges => 'Abandonner';

  @override
  String get silhouetteMarksLegend => 'Repères Silhouette';
  @override
  String get silhouetteMarksNote =>
      'Repères fixes : les cartes restent dans leur zone.';
  @override
  String get cutFileOnlyA4 =>
      'Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm.';
  @override
  String get exportCutFile => 'Exporter le fichier de coupe (.studio3)';
  @override
  String get cutFileSaved => 'Fichier de coupe enregistré';
  @override
  String get cutFileFailed => 'Le fichier de coupe n’a pas pu être écrit.';
  @override
  String get calibrationOffsetNote =>
      'Sur la feuille imprimée seulement : le fichier de coupe garde la '
      'grille centrée.';
}
