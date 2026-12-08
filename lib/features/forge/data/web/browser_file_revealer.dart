import 'package:path/path.dart' as p;

import '../../domain/ports/file_revealer.dart';
import 'browser_bindings.dart';
import 'virtual_files.dart';

/// « Révéler » et « Ouvrir » sur le web (EN-005 AC-5) : un fichier est
/// **téléchargé** ; un PDF ouvert part dans un **nouvel onglet** (visionneuse
/// du navigateur), ou en téléchargement si la fenêtre est bloquée. Un
/// dossier ou un chemin absent ne fait rien.
class BrowserFileRevealer implements FileRevealer {
  const BrowserFileRevealer({required this.files, required this.browser});

  final VirtualFiles files;
  final BrowserFiles browser;

  bool _isFile(String path) {
    try {
      return files.exists(path);
    } on ArgumentError {
      return false;
    }
  }

  @override
  Future<void> reveal(String path) async {
    if (!_isFile(path)) return;
    browser.download(p.posix.basename(path), files.read(path), mimeOf(path));
  }

  @override
  Future<void> open(String path) async {
    if (!_isFile(path)) return;
    final bytes = files.read(path);
    final mime = mimeOf(path);
    if (mime == 'application/pdf' && browser.openInTab(bytes, mime)) return;
    browser.download(p.posix.basename(path), bytes, mime);
  }

  static String mimeOf(String path) => switch (p.posix.extension(path)) {
    '.pdf' => 'application/pdf',
    '.zip' => 'application/zip',
    '.txt' => 'text/plain',
    _ => 'application/octet-stream',
  };
}
