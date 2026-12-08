import 'package:desktop_drop/desktop_drop.dart';

import '../features/forge/data/web/virtual_files.dart';
import '../features/forge/data/web/web_pickers.dart';
import '../features/forge/presentation/widgets/design_tiles.dart'
    show DroppedFileResolver;

/// Dépôt d'une image de design sur le web (EN-005 AC-7) : le navigateur ne
/// donne qu'une URL `blob:` ; on lit les octets et on les range dans
/// `/support/picked/`, comme un fichier choisi.
DroppedFileResolver webDropResolver(
  VirtualFiles files, {
  DateTime Function() clock = DateTime.now,
}) =>
    (DropItem file) async =>
        storePicked(files, file.name, await file.readAsBytes(), clock: clock);
