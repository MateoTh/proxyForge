import '../../domain/models/upscayl_status.dart';
import '../../domain/ports/upscayl_locator.dart';

/// Provisoire (FT-002) : aucune détection encore implémentée → `missing`,
/// ce qui affiche honnêtement « Upscayl introuvable ». Remplacé à FT-005.
class UnavailableUpscaylLocator implements UpscaylLocator {
  const UnavailableUpscaylLocator();

  @override
  Future<UpscaylStatus> detect() async => const UpscaylMissing();
}
