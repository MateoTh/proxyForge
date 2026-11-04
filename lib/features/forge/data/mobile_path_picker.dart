import '../domain/ports/pickers.dart';
import 'file_picker_pickers.dart';

/// Mobile (EN-001) : le dossier de sortie est fixé (Documents de l'app),
/// donc pas de sélecteur de dossier ; l'image de dos passe par le sélecteur
/// de fichiers du système.
class MobilePathPicker implements PathPicker {
  const MobilePathPicker({this._images = const FilePickerPathPicker()});

  final PathPicker _images;

  @override
  Future<String?> pickDirectory() async => null;

  @override
  Future<String?> pickImage({bool fromFiles = false}) =>
      fromFiles ? _images.pickImage(fromFiles: true) : _images.pickImage();
}
