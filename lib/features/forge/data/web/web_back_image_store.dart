import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../domain/models/print_settings.dart';
import '../../domain/ports/back_image_store.dart';
import 'virtual_files.dart';
import '../../domain/game/game_id.dart';

/// Dos intégrés du web (EN-005 AC-5) : copiés depuis le bundle dans
/// `/cache/backs/<fichier de l'asset>` au premier usage ; une copie n'est
/// réutilisée que si elle a la taille de l'asset courant (comme
/// `AssetBackImageStore`).
class WebBackImageStore implements BackImageStore {
  const WebBackImageStore({required this.files, required this.bundle});

  static const String directory = '/cache/backs';

  final VirtualFiles files;
  final AssetBundle bundle;

  @override
  Future<String> materialize(
    BackPreset preset, {
    GameId game = GameId.magic,
  }) async {
    final path = p.posix.join(directory, preset.fileNameFor(game)!);
    final data = await bundle.load(preset.assetFor(game)!);
    if (files.exists(path) && files.length(path) == data.lengthInBytes) {
      return path;
    }
    await files.write(
      path,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return path;
  }
}
