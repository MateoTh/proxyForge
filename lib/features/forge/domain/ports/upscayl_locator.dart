import '../models/upscayl_status.dart';

/// Port : détection d'une installation Upscayl existante (jamais embarquée).
abstract interface class UpscaylLocator {
  Future<UpscaylStatus> detect();
}
