import 'package:equatable/equatable.dart';

import '../../../domain/models/custom_layout.dart';

/// FT-137 (ED6c) : perso supprimée, gardée le temps du toast « Annuler »,
/// avec sa place dans la liste.
class LayoutUndo extends Equatable {
  const LayoutUndo({required this.layout, required this.index});

  final CustomLayout layout;
  final int index;

  @override
  List<Object?> get props => [layout, index];
}

/// FT-137 L3 (H5) : suite de « Exporter le fichier de coupe (.studio3) ».
enum CutFileNotice { saved, failed }
