import 'package:equatable/equatable.dart';

import 'print_settings.dart';

/// Origine d'une copie (FT-137 ED2) : une disposition fixe ou une perso.
sealed class LayoutSource extends Equatable {
  const LayoutSource();
}

/// Une des trois fixes, sur le papier choisi.
final class FixedLayoutSource extends LayoutSource {
  const FixedLayoutSource(this.kind);

  final CutLayout kind;

  @override
  List<Object?> get props => [kind];
}

/// Une perso, par son identifiant.
final class CustomLayoutSource extends LayoutSource {
  const CustomLayoutSource(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
