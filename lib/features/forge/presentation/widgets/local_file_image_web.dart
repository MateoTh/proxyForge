import 'package:flutter/painting.dart';

/// Web : pas de disque. Les vignettes locales passent par `webThumbnail`
/// (fichiers virtuels) ; ce repli n'est atteint que par erreur.
ImageProvider localFileImage(String path) =>
    throw UnsupportedError('fichier local sur le web : $path');
