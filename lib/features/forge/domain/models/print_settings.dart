import 'package:equatable/equatable.dart';

import '../color_correction.dart';
import '../game/game_id.dart';
import 'custom_layout.dart';
import '../../../../l10n/fr/domain_labels_fr.dart';

/// Papiers proposés (FT-010) ; dimensions **portrait** en mm. L'orientation
/// est choisie par le planificateur, pas par l'utilisateur.
enum PaperSize {
  a4(210, 297, 'A4'),
  a3(297, 420, 'A3'),
  letter(215.9, 279.4, 'Letter'),
  tabloid(279.4, 431.8, 'Tabloid');

  const PaperSize(this.widthMm, this.heightMm, this.label);

  final double widthMm;
  final double heightMm;
  final String label;

  /// Papier obtenu en coupant celui-ci en deux (FT-016) : la feuille est
  /// alors composée de deux demi-feuilles mises en page comme ce papier.
  PaperSize? get half => switch (this) {
    a3 => a4,
    tabloid => letter,
    a4 || letter => null,
  };
}

/// Fond perdu autour de chaque carte : la tuile fait `carte + 2 × mm`.
enum Bleed {
  none(0),
  mm1(1),
  mm2(2),
  mm3(3);

  const Bleed(this.mm);

  final double mm;
}

/// Recto-verso : désactivé (chaque face occupe un emplacement) ou pages
/// entrelacées recto / verso, le verso en miroir autour du bord de pliage.
/// « Bord long » / « court » désignent un bord **de la feuille** : l'axe du
/// miroir en découle via [FlipHinge] (FT-055), il n'est donc pas le même en
/// portrait et en paysage.
enum Duplex { off, longEdge, shortEdge }

/// Charnière du retournement recto-verso (FT-055) : le bord de la feuille
/// autour duquel l'imprimante la retourne. Retourner la feuille revient à
/// faire le miroir de la grille par rapport à cet axe — la page des rectos,
/// elle, ne change jamais.
enum FlipHinge {
  /// Bord haut/bas : la feuille se retourne comme un calendrier, le dos de la
  /// carte dont le recto est en (c, r) va en (c, R − 1 − r).
  horizontal,

  /// Bord gauche/droite : la feuille se retourne comme un livre, le dos de la
  /// carte dont le recto est en (c, r) va en (C − 1 − c, r).
  vertical;

  bool get mirrorsColumns => this == vertical;

  /// FT-056 : le pilote pose la page verso à l'endroit **dans la vue
  /// retournée**. Par le haut (calendrier), cette vue est à l'envers du recto :
  /// un dos posé à l'endroit dans le fichier ressort tête-bêche, il faut
  /// tourner son image de 180° dans sa case. Par le côté (livre), le haut de
  /// la feuille reste en haut : rien à tourner.
  bool get rotatesBacks => this == horizontal;
}

/// Comment la feuille est découpée après impression (FT-058).
enum CutLayout {
  /// Grille serrée — massicot.
  guillotine,

  /// Deux bandes de quatre, calage 1 cm — presse à emporte-pièce.
  press,

  /// Planches aux repères de Silhouette Card Maker (FT-081) : 4 × 2 paysage
  /// par A4 / Letter, découpées à la machine avec le gabarit SCM.
  silhouette,
}

/// Traits posés sur les cartes elles-mêmes (FT-059), dans les deux découpes :
/// aucun, droits aux coins (FT-013) ou arrondis, qui épousent le coin réel.
enum CardMarks { none, straight, rounded }

/// Traits de coupe : au recto (on découpe côté image) ou nulle part. Jamais
/// au verso d'une feuille de cartes (FT-081) ; seule la planche de
/// calibrage en porte au verso.
enum CutMarks {
  front,
  none;

  bool get onFront => this == front;
}

/// Où le filet des traits aux cartes se pose par rapport au bord de la
/// carte (FT-132) : dehors (FT-052, rien sur la carte), dedans (contre le
/// bord, sur la carte) ou à cheval sur le bord.
enum CardMarkPlacement { outside, inside, both }

/// Couleur des traits aux cartes (FT-132). `black` : filet noir doublé d'un
/// liseré blanc (rendu d'avant FT-132) ; `gray` : gris 50 %, sans liseré ;
/// `white` : filet blanc doublé d'un liseré noir.
enum CardMarkColor { black, gray, white }

/// Ce qui s'imprime d'une carte à deux faces de jeu (FT-132) : l'avant,
/// l'arrière ou les deux (comportement d'avant FT-132).
enum TwoSidedPrint { front, back, both }

const Object _unset = Object();

/// Réglages d'impression (FT-010), portés par `ForgeSettings.print`.
/// Défauts : A3 (ce que l'utilisateur imprime), 1 mm (Proxxied), bord long,
/// traits au **recto** (retour utilisateur du 2026-09-09 : il coupe côté
/// image ; plus de traits au verso depuis FT-081), pas d'image de dos.
class PrintSettings extends Equatable {
  const PrintSettings({
    this.paper = PaperSize.a3,
    this.bleed = Bleed.mm1,
    this.duplex = Duplex.longEdge,
    this.cutMarks = CutMarks.front,
    this.cutLayout = CutLayout.guillotine,
    this.cardMarks = CardMarks.straight,
    this.backImagePath,
    this.backPreset,
    this.colorPreset = ColorPreset.neutral,
    this.customMidtones = 0,
    this.customVibrance = 0,
    this.cardMarkPlacement = CardMarkPlacement.outside,
    this.cardMarkLength = 2.5,
    this.cardMarkWidth = 0.1,
    this.cardMarkColor = CardMarkColor.black,
    this.twoSided = TwoSidedPrint.both,
    this.layouts = const [],
    this.layoutId,
  });

  // FT-132 (Q2) : bornes et pas du détail des traits aux cartes, en mm.
  static const double cardMarkLengthMin = 1;
  static const double cardMarkLengthMax = 6;
  static const double cardMarkLengthStep = 0.5;
  static const double cardMarkWidthMin = 0.05;
  static const double cardMarkWidthMax = 0.5;
  static const double cardMarkWidthStep = 0.05;

  /// Longueur [mm] bornée et arrondie au pas (FT-132).
  static double clampCardMarkLength(double mm) =>
      _snap(mm, cardMarkLengthMin, cardMarkLengthMax, cardMarkLengthStep);

  /// Épaisseur [mm] bornée et arrondie au pas (FT-132).
  static double clampCardMarkWidth(double mm) =>
      _snap(mm, cardMarkWidthMin, cardMarkWidthMax, cardMarkWidthStep);

  /// Arrondi au pas en nombre entier de pas, puis retour en décimal par
  /// division (`3 × 0,05` donnerait 0,15000000000000002).
  static double _snap(double v, double min, double max, double step) {
    final steps = (v.clamp(min, max) / step).round();
    final perUnit = (1 / step).round();
    return steps / perUnit;
  }

  final PaperSize paper;
  final Bleed bleed;
  final Duplex duplex;
  final CutMarks cutMarks;

  /// Massicot (défaut) ou Presse (FT-058).
  final CutLayout cutLayout;

  /// Traits aux cartes (FT-059) ; ignorés par le plan si `cutMarks` est
  /// `none` jusqu'à FT-132 R3 (indépendance, E2).
  final CardMarks cardMarks;

  /// Image posée au dos des cartes sans verso (recto-verso). `null` : vide.
  /// C'est **la** valeur lue par le pipeline ; un dos intégré (FT-030) y met
  /// le chemin de sa copie matérialisée.
  final String? backImagePath;

  /// Dos intégré choisi (FT-030), pour l'affichage ; `null` : aucune ou une
  /// image personnalisée.
  final BackPreset? backPreset;

  /// Couleur d'impression (FT-060) ; `neutral` (défaut) = PDF d'avant.
  final ColorPreset colorPreset;

  /// Curseurs de `Personnalisé`, gardés quand on repasse par un préréglage.
  final int customMidtones;
  final int customVibrance;

  /// Détail des traits aux cartes (FT-132), lu par le plan des planches.
  final CardMarkPlacement cardMarkPlacement;

  /// Droits : longueur du trait depuis le coin ; arrondis : longueur de
  /// l'amorce qui prolonge l'arc. En mm.
  final double cardMarkLength;

  /// Épaisseur du filet, en mm (le liseré a la même).
  final double cardMarkWidth;
  final CardMarkColor cardMarkColor;

  /// Cartes à deux faces de jeu (FT-132).
  final TwoSidedPrint twoSided;

  /// Dispositions perso (FT-137), dans l'ordre de création.
  final List<CustomLayout> layouts;

  /// Perso choisie (FT-137) ; `null` : la fixe [cutLayout]. Quand elle est
  /// posée, [cutLayout] porte son type (Q8) : une version plus ancienne qui
  /// relit les réglages retombe sur cette fixe.
  final String? layoutId;

  /// La perso choisie, si elle existe et qu'elle est faite pour le papier
  /// courant (M6, Q13) ; sinon la fixe [cutLayout] s'applique.
  CustomLayout? get activeLayout {
    final id = layoutId;
    if (id == null) return null;
    for (final l in layouts) {
      if (l.id == id) return l.paper == paper ? l : null;
    }
    return null;
  }

  /// Q13 : changer de papier laisse une perso faite pour un autre papier ;
  /// l'impression prend la fixe du même type, et revenir au papier d'origine
  /// ne la re-sélectionne pas.
  PrintSettings withPaper(PaperSize paper) {
    final active = activeLayout;
    if (active == null || active.paper == paper) {
      return copyWith(paper: paper);
    }
    return copyWith(paper: paper, layoutId: null);
  }

  /// Choisir une disposition fixe oublie la perso.
  PrintSettings withCutLayout(CutLayout layout) =>
      copyWith(cutLayout: layout, layoutId: null);

  /// Choisir une perso du papier courant ; sans effet sur une perso
  /// introuvable ou faite pour un autre papier (grisée, M6).
  PrintSettings withLayout(String id) {
    for (final l in layouts) {
      if (l.id == id && l.paper == paper) {
        return copyWith(layoutId: id, cutLayout: l.kind);
      }
    }
    return this;
  }

  /// Ajoute [layout], ou remplace la perso de même identifiant à sa place.
  PrintSettings saveLayout(CustomLayout layout) {
    final index = layouts.indexWhere((l) => l.id == layout.id);
    final next = [...layouts];
    if (index < 0) {
      next.add(layout);
    } else {
      next[index] = layout;
    }
    final chosen = layoutId == layout.id;
    return copyWith(layouts: next, cutLayout: chosen ? layout.kind : cutLayout);
  }

  /// Retire la perso [id] ; si c'était la disposition en cours, l'impression
  /// revient à Massicot (ED6b).
  PrintSettings removeLayout(String id) {
    final next = [
      for (final l in layouts)
        if (l.id != id) l,
    ];
    if (layoutId != id) return copyWith(layouts: next);
    return copyWith(
      layouts: next,
      layoutId: null,
      cutLayout: CutLayout.guillotine,
    );
  }

  PrintSettings withCardMarkLength(double mm) =>
      copyWith(cardMarkLength: clampCardMarkLength(mm));

  PrintSettings withCardMarkWidth(double mm) =>
      copyWith(cardMarkWidth: clampCardMarkWidth(mm));

  /// Correction appliquée à toutes les images du PDF.
  ColorCorrection get colorCorrection =>
      colorPreset.fixed ??
      ColorCorrection(midtones: customMidtones, vibrance: customVibrance);

  /// Le premier passage en `Personnalisé` part des valeurs du préréglage
  /// affiché ; ensuite les curseurs gardent leurs propres valeurs.
  PrintSettings withColorPreset(ColorPreset preset) {
    final untouched = customMidtones == 0 && customVibrance == 0;
    if (preset == ColorPreset.custom &&
        colorPreset != ColorPreset.custom &&
        untouched) {
      final from = colorCorrection;
      return copyWith(
        colorPreset: preset,
        customMidtones: from.midtones,
        customVibrance: from.vibrance,
      );
    }
    return copyWith(colorPreset: preset);
  }

  /// Curseurs de `Personnalisé`, bornés et arrondis au pas.
  PrintSettings withCustomColor({int? midtones, int? vibrance}) {
    final c = ColorCorrection.clamped(
      midtones: midtones ?? customMidtones,
      vibrance: vibrance ?? customVibrance,
    );
    return copyWith(customMidtones: c.midtones, customVibrance: c.vibrance);
  }

  PrintSettings copyWith({
    PaperSize? paper,
    Bleed? bleed,
    Duplex? duplex,
    CutMarks? cutMarks,
    CutLayout? cutLayout,
    CardMarks? cardMarks,
    Object? backImagePath = _unset,
    Object? backPreset = _unset,
    ColorPreset? colorPreset,
    int? customMidtones,
    int? customVibrance,
    CardMarkPlacement? cardMarkPlacement,
    double? cardMarkLength,
    double? cardMarkWidth,
    CardMarkColor? cardMarkColor,
    TwoSidedPrint? twoSided,
    List<CustomLayout>? layouts,
    Object? layoutId = _unset,
  }) {
    return PrintSettings(
      paper: paper ?? this.paper,
      bleed: bleed ?? this.bleed,
      duplex: duplex ?? this.duplex,
      cutMarks: cutMarks ?? this.cutMarks,
      cutLayout: cutLayout ?? this.cutLayout,
      cardMarks: cardMarks ?? this.cardMarks,
      backImagePath: backImagePath == _unset
          ? this.backImagePath
          : backImagePath as String?,
      backPreset: backPreset == _unset
          ? this.backPreset
          : backPreset as BackPreset?,
      colorPreset: colorPreset ?? this.colorPreset,
      customMidtones: customMidtones ?? this.customMidtones,
      customVibrance: customVibrance ?? this.customVibrance,
      cardMarkPlacement: cardMarkPlacement ?? this.cardMarkPlacement,
      cardMarkLength: cardMarkLength ?? this.cardMarkLength,
      cardMarkWidth: cardMarkWidth ?? this.cardMarkWidth,
      cardMarkColor: cardMarkColor ?? this.cardMarkColor,
      twoSided: twoSided ?? this.twoSided,
      layouts: layouts ?? this.layouts,
      layoutId: layoutId == _unset ? this.layoutId : layoutId as String?,
    );
  }

  @override
  List<Object?> get props => [
    paper,
    bleed,
    duplex,
    cutMarks,
    cutLayout,
    cardMarks,
    backImagePath,
    backPreset,
    colorPreset,
    customMidtones,
    customVibrance,
    cardMarkPlacement,
    cardMarkLength,
    cardMarkWidth,
    cardMarkColor,
    twoSided,
    layouts,
    layoutId,
  ];
}

/// Dos de carte livrés avec l'app (FT-030) : images fournies par l'utilisateur
/// le 2026-09-09, rognées au bord de la carte, 1490 × 2080, JPEG.
///
/// FT-114 AC-9 : [classic] est le dos « Officiel » du jeu courant ; celui de
/// Pokémon est `assets/backs/pokemon.jpg` (745 × 1040, Bulbagarden
/// Archives, coins remplis du bleu du cadre).
enum BackPreset {
  classic('assets/backs/classic.jpg'),
  classicPlain('assets/backs/classic-plain.jpg'),
  proxy('assets/backs/proxy.jpg');

  const BackPreset(this.assetPath);

  final String assetPath;

  /// FT-130 L4 : le français vit dans `lib/l10n/fr/domain_labels_fr.dart` ;
  /// les écrans passent par `AppStrings.backPresetLabel`.
  String get label => backPresetLabelFr(this);

  /// Nom du fichier matérialisé dans le cache.
  String get fileName => assetPath.split('/').last;

  /// L'asset de ce dos pour le jeu [game] (FT-114). EN-007 : `null` quand
  /// le jeu n'a pas de dos « Officiel » embarqué ; la FT du jeu l'ajoute ici
  /// une fois l'image approuvée.
  String? assetFor(GameId game) => switch ((this, game)) {
    (BackPreset.classic, GameId.magic) => assetPath,
    (BackPreset.classic, GameId.pokemon) => 'assets/backs/pokemon.jpg',
    // EN-007 : `Back-EN.png` de Yugipedia (927 × 1353), coins remplis de la
    // couleur du bord ; téléchargement approuvé par Matéo le 2026-12-10.
    (BackPreset.classic, GameId.yugioh) => 'assets/backs/yugioh.jpg',
    (BackPreset.classic, _) => null,
    _ => assetPath,
  };

  /// Ce dos est proposé pour le jeu [game].
  bool availableFor(GameId game) => assetFor(game) != null;

  /// Nom du fichier matérialisé pour le jeu [game] ; `null` sans asset.
  String? fileNameFor(GameId game) => assetFor(game)?.split('/').last;
}
