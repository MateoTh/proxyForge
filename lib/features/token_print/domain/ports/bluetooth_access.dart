/// Disponibilité du Bluetooth pour trouver l'imprimante (FT-072).
enum BluetoothAvailability { ready, off, denied, unsupported }

/// Port : autorisation et état du Bluetooth.
abstract interface class BluetoothAccess {
  /// Demande l'autorisation si besoin, puis rend l'état.
  Future<BluetoothAvailability> request();

  /// Changements d'état (Bluetooth rallumé, autorisation accordée).
  Stream<BluetoothAvailability> get changes;

  /// Réglages de l'app dans le système.
  Future<void> openSettings();
}
