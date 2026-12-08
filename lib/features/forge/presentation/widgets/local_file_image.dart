// EN-005 : image d'un fichier local, sans `dart:io` dans les widgets — le
// web n'a pas de disque (ses vignettes passent par `webThumbnail`).
export 'local_file_image_io.dart'
    if (dart.library.js_interop) 'local_file_image_web.dart';
