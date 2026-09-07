import '../models/upscayl_status.dart';

/// Port : détection d'une installation Upscayl existante (jamais embarquée).
abstract interface class UpscaylLocator {
  /// [override] : chemin désigné à la main (`.app` ou binaire). `null` =
  /// détection automatique.
  Future<UpscaylStatus> detect({String? override});
}
