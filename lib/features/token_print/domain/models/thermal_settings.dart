import 'package:equatable/equatable.dart';

/// Noirceur d'impression : énergie de la tête (commande `AF`). Valeurs
/// **provisoires**, à régler sur l'appareil (EN-002, journal de pivot).
enum ThermalDensity {
  light(8000),
  normal(12000),
  dark(16000);

  const ThermalDensity(this.energy);

  final int energy;
}

class ThermalSettings extends Equatable {
  const ThermalSettings({
    this.density = ThermalDensity.normal,
    this.feedAfter = 80,
  });

  final ThermalDensity density;

  /// Avance après le ticket, en points (8 / mm) : de quoi le déchirer.
  final int feedAfter;

  @override
  List<Object?> get props => [density, feedAfter];
}
