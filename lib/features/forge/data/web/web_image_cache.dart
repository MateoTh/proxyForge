import 'package:path/path.dart' as p;

import '../../domain/image_cache_naming.dart';
import '../../domain/models/cache_stats.dart';
import '../../domain/models/cached_image.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/ports/cache_inspector.dart';
import '../../domain/ports/image_cache.dart';
import '../scryfall_image_downloader.dart';
import 'virtual_files.dart';
import '../../domain/models/source_error.dart';
import '../image_to_png.dart';
import '../yugioh/yugipedia_images.dart';

/// Cache des PNG Scryfall du web (EN-005 AC-5), dans `/cache/scryfall/` : le
/// temps de la visite. Un fichier vide compte pour un miss.
class WebImageCache implements ImageCache, CacheInspector {
  const WebImageCache({
    required this.files,
    required this.downloader,
    this.kept,
  });

  static const String directory = '/cache/scryfall';

  final VirtualFiles files;
  final ScryfallImageDownloader downloader;

  /// FT-118 : les images de Yugipedia, téléchargées une fois par visite et
  /// partagées avec les vignettes ; `null` : aucun hôte gardé.
  final YugipediaImages? kept;

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    final path = p.posix.join(directory, cacheFileName(key, face.side));
    if (files.exists(path) && files.length(path) > 0) {
      return CachedImage(path: path, fromCache: true);
    }
    List<int> bytes;
    final store = kept;
    if (store != null && YugipediaImages.keeps(face.imageUrl)) {
      final had = store.has(face.imageUrl);
      final keptPath = await store.path(face.imageUrl);
      bytes = files.read(keptPath);
      // Un PNG est servi d'où il est : pas de seconde copie en mémoire
      // (les originaux de Yugipedia pèsent jusqu'à 1,3 Mo).
      if (!needsPngConversion(bytes)) {
        return CachedImage(path: keptPath, fromCache: had);
      }
    } else {
      bytes = await downloader.download(face.imageUrl);
    }
    // EN-007 : JPEG et WebP sont réécrits en PNG, comme sur disque.
    if (needsPngConversion(bytes)) {
      final png = decodeToPng(bytes);
      if (png == null) throw const SourceRejected(status: 415, details: null);
      bytes = png;
    }
    await files.write(path, bytes);
    return CachedImage(path: path, fromCache: false);
  }

  List<String> get _pngs => [
    for (final f in files.list(directory))
      if (f.endsWith('.png')) f,
  ];

  @override
  Future<CacheStats?> stats() async {
    final pngs = [..._pngs, ...?kept?.kept];
    return CacheStats(
      path: directory,
      bytes: pngs.fold(0, (sum, f) => sum + files.length(f)),
      imageCount: pngs.length,
    );
  }

  @override
  Future<void> clear() async {
    for (final f in _pngs) {
      await files.delete(f);
    }
    await kept?.clear();
  }
}
