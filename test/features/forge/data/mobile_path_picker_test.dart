import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/mobile_path_picker.dart';
import 'package:proxyforge/features/forge/domain/ports/pickers.dart';

class _FakeImages implements PathPicker {
  int directoryCalls = 0;
  int imageCalls = 0;

  @override
  Future<String?> pickDirectory() async {
    directoryCalls++;
    return '/should/never/be/used';
  }

  @override
  Future<String?> pickImage({bool fromFiles = false}) async {
    imageCalls++;
    return '/photos/back.jpg';
  }
}

/// EN-001 AC-4 : sur mobile, pas de sélecteur de dossier (sortie fixée dans
/// Documents) ; l'image de dos passe par le sélecteur de fichiers.
void main() {
  group('EN-001 AC-4 — MobilePathPicker', () {
    test('AC-4 - pickDirectory is unsupported and returns null', () async {
      final images = _FakeImages();
      final picker = MobilePathPicker(images: images);

      expect(await picker.pickDirectory(), isNull);
      expect(images.directoryCalls, 0);
    });

    test('AC-4 - pickImage delegates to the file picker', () async {
      final images = _FakeImages();
      final picker = MobilePathPicker(images: images);

      expect(await picker.pickImage(), '/photos/back.jpg');
      expect(images.imageCalls, 1);
    });
  });
}
