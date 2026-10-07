import 'package:equatable/equatable.dart';

import 'thermal_settings.dart';

/// Imprimante associée : retrouvée au scan par son identifiant BLE.
class SavedPrinter extends Equatable {
  const SavedPrinter({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// Préférences d'impression thermique, gardées d'un lancement à l'autre
/// (FT-070).
class TokenPrintPrefs extends Equatable {
  const TokenPrintPrefs({this.printer, this.density = ThermalDensity.normal});

  final SavedPrinter? printer;
  final ThermalDensity density;

  TokenPrintPrefs withPrinter(SavedPrinter? printer) =>
      TokenPrintPrefs(printer: printer, density: density);

  TokenPrintPrefs withDensity(ThermalDensity density) =>
      TokenPrintPrefs(printer: printer, density: density);

  @override
  List<Object?> get props => [printer, density];
}
