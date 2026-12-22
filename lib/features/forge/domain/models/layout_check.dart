import 'package:equatable/equatable.dart';

/// Ce qui dépasse d'une limite, côté par côté, en mm arrondis au 0,05
/// supérieur (FT-137) ; 0 = rien.
class Overflow extends Equatable {
  const Overflow({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool get any => left > 0 || top > 0 || right > 0 || bottom > 0;

  @override
  List<Object?> get props => [left, top, right, bottom];
}

/// Contrôles d'une disposition perso (FT-137 AC-3, ED5, ED5b, ED7b) :
/// dépasser de la feuille ou de la zone des repères est une erreur
/// (enregistrement refusé), de la zone imprimable un avertissement. La
/// taille de la grille, fond perdu compris, sert à la légende de l'éditeur.
class LayoutCheck extends Equatable {
  const LayoutCheck({
    required this.gridWidth,
    required this.gridHeight,
    this.sheet = const Overflow(),
    this.printable = const Overflow(),
    this.marks = const Overflow(),
  });

  final double gridWidth;
  final double gridHeight;
  final Overflow sheet;
  final Overflow printable;
  final Overflow marks;

  bool get isError => sheet.any || marks.any;

  bool get isWarning => !isError && printable.any;

  @override
  List<Object?> get props => [gridWidth, gridHeight, sheet, printable, marks];
}
