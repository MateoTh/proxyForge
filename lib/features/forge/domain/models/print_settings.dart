import 'package:equatable/equatable.dart';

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
enum Duplex { off, longEdge, shortEdge }

/// Où tracer les traits de coupe : au recto seulement (défaut : on découpe
/// côté image), au verso seulement (recto propre — sans page verso, sur
/// l'unique face), sur toutes les pages, ou nulle part.
enum CutMarks {
  front,
  back,
  both,
  none;

  bool get onFront => this == front || this == both;

  bool get onBack => this == back || this == both;
}

/// Ce que Forger produit.
enum OutputKind {
  zip,
  pdf,
  both;

  bool get wantsZip => this != pdf;

  bool get wantsPdf => this != zip;
}

const Object _unset = Object();

/// Réglages d'impression (FT-010), portés par `ForgeSettings.print`.
/// Défauts : A3 (ce que l'utilisateur imprime), 1 mm (Proxxied), bord long,
/// traits au **recto** (retour utilisateur du 2026-09-09 : il coupe côté
/// image ; « verso » et « les deux » restent disponibles), pas d'image de dos.
class PrintSettings extends Equatable {
  const PrintSettings({
    this.paper = PaperSize.a3,
    this.bleed = Bleed.mm1,
    this.duplex = Duplex.longEdge,
    this.cutMarks = CutMarks.front,
    this.backImagePath,
  });

  final PaperSize paper;
  final Bleed bleed;
  final Duplex duplex;
  final CutMarks cutMarks;

  /// Image posée au dos des cartes sans verso (recto-verso). `null` : vide.
  final String? backImagePath;

  PrintSettings copyWith({
    PaperSize? paper,
    Bleed? bleed,
    Duplex? duplex,
    CutMarks? cutMarks,
    Object? backImagePath = _unset,
  }) {
    return PrintSettings(
      paper: paper ?? this.paper,
      bleed: bleed ?? this.bleed,
      duplex: duplex ?? this.duplex,
      cutMarks: cutMarks ?? this.cutMarks,
      backImagePath: backImagePath == _unset
          ? this.backImagePath
          : backImagePath as String?,
    );
  }

  @override
  List<Object?> get props => [paper, bleed, duplex, cutMarks, backImagePath];
}
