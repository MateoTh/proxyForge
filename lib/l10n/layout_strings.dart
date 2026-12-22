// FT-137 L2 : textes de la liste des dispositions et de l'éditeur (contrat
// UI de la spec, Annexe A et H1 à H4). Le français est celui de la maquette
// `refs/editeur-dispositions` ; l'anglais, une proposition à relire.
import '../features/forge/domain/models/layout_check.dart';
import '../features/forge/domain/models/print_settings.dart';
import '../features/forge/domain/models/print_plan.dart';

abstract interface class LayoutStrings {
  // --- Liste (ED1, ED1b, ED6d, ED9, ED11) -------------------------------------

  /// Libellé de la liste : « Disposition ».
  String get layoutRowLabel;

  /// Légende des perso : « Mes dispositions ».
  String get myLayoutsLegend;

  /// Dernière ligne : « Nouvelle disposition… ».
  String get newLayoutRow;

  /// Résumé d'une ligne : « A4 portrait · 3 × 3 · 9 cartes ». [shape] est
  /// « 3 × 3 » ou, pour une feuille coupée en deux, « 2 × (3 × 3) ».
  String layoutSummary(
    PaperSize paper,
    PageOrientation orientation,
    String shape,
    int cards,
  );

  /// Perso grisée sous un autre papier : « pour A4 ».
  String layoutForPaper(PaperSize paper);

  /// H4 : perso grisée, trop grande pour les cartes du jeu.
  String layoutTooLarge(String game);

  String get layoutEditTooltip;
  String get layoutDuplicateTooltip;
  String get layoutDeleteTooltip;

  /// Seule action d'une fixe : « Dupliquer pour modifier ».
  String get layoutDuplicateToEdit;

  /// Note du téléphone et du web étroit (ED9).
  String get layoutMobileNote;

  /// Nom d'une copie : « Massicot — copie ».
  String layoutCopyName(String origin);

  // --- Création (ED2) ---------------------------------------------------------

  String get newLayoutTitle;
  String get layoutNameLabel;
  String get layoutOriginLabel;
  String get layoutPaperLabel;
  String get layoutPaperChosen;
  String get layoutPaperNote;
  String get layoutCancel;
  String get layoutCreateAndEdit;

  // --- Éditeur, barre et feuille (ED3) ----------------------------------------

  String get layoutBackTooltip;

  /// Nom du champ pour les lecteurs d'écran : « Nom de la disposition ».
  String get layoutNameField;

  /// « copie de Massicot ».
  String layoutCopyOf(String origin);
  String get layoutDuplicate;
  String get layoutDelete;

  /// Mention d'un emplacement vide : « vide ».
  String get emptySlot;

  /// « Emplacement 9 », pour les lecteurs d'écran.
  String slotLabel(int number);

  /// « A4 portrait · grille 195 × 270 mm, fond perdu compris ».
  String gridLegend(
    PaperSize paper,
    PageOrientation orientation,
    double width,
    double height,
  );

  // --- Éditeur, colonne -------------------------------------------------------

  /// « 9 cartes par planche ».
  String cardsPerSheet(int cards);

  /// « Cartes de 63 × 88 mm. Fond perdu : 1 mm, réglé dans Impression. »
  String cardsReminder(double width, double height, Bleed bleed);
  String get orientationLabel;
  String orientationValue(PageOrientation orientation);
  String get columnsLabel;
  String get rowsLabel;
  String get gapXLabel;
  String get gapYLabel;
  String get offsetLegend;
  String get offsetXLabel;
  String get offsetYLabel;
  String get gridCentred;
  String get recentre;
  String get keyboardNote;

  /// Décalage signé : « +0,15 mm », « −0,05 mm », « 0 mm ».
  String signedMm(double mm);

  /// Écart : « 1,25 mm ».
  String gapMm(double mm);

  /// Nombre tapé dans un champ, sans unité : « 1,25 » ; `null` s'il ne se
  /// lit pas.
  double? parseMm(String text);
  String get emptySlotsLabel;
  String get emptySlotsNone;

  /// « 1 vide : n° 9 », « 2 vides : n° 3, 9 ».
  String emptySlotsSummary(List<int> numbers);
  String get fillAll;
  String get emptySlotsHint;

  // --- Éditeur, pied ----------------------------------------------------------

  String get layoutSaved;
  String get layoutUnsaved;
  String get layoutFixOverflow;
  String get layoutSave;

  /// H2.
  String get layoutNameEmpty;
  String get layoutNameTaken;

  // --- Dépassements (ED5, ED5b, ED7b) -----------------------------------------

  String sheetOverflow(Overflow overflow);
  String get sheetOverflowAdvice;
  String printableOverflow(Overflow overflow);
  String get printableOverflowAdvice;
  String marksOverflow(Overflow overflow);

  // --- Supprimer (ED6b, ED6c) et abandonner (H3) ------------------------------

  String get deleteLayoutTitle;
  String deleteCurrentLayoutBody(String name, String fallback);
  String layoutDeleted(String name);
  String get discardTitle;
  String discardBody(String name);
  String get keepEditing;
  String get discardChanges;

  // --- Copie de Silhouette (ED7, ED12, H1) ------------------------------------

  String get silhouetteMarksLegend;
  String get silhouetteMarksNote;
  String get cutFileOnlyA4;

  /// FT-137 L3 (ED7, H5) : export du fichier de coupe.
  String get exportCutFile;
  String get cutFileSaved;
  String get cutFileFailed;
  String get calibrationOffsetNote;
}
