import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/ports/workspace.dart';

/// `<temp>/pf_<aléa>/{raw,upscaled}` — noms courts (limite Windows), jamais
/// dans le dossier de sortie, supprimé à `dispose()`.
class TempWorkspaceFactory implements WorkspaceFactory {
  const TempWorkspaceFactory();

  @override
  Future<Workspace> create() async {
    final root = await Directory.systemTemp.createTemp('pf_');
    final raw = await Directory(p.join(root.path, 'raw')).create();
    final up = await Directory(p.join(root.path, 'upscaled')).create();
    return TempWorkspace._(root, raw.path, up.path);
  }
}

class TempWorkspace implements Workspace {
  TempWorkspace._(this._root, this.rawDir, this.upscaledDir);

  final Directory _root;

  @override
  final String rawDir;

  @override
  final String upscaledDir;

  @override
  Future<void> copyIn(String sourcePath, String name) async {
    await File(sourcePath).copy(p.join(rawDir, name));
  }

  @override
  String upscaledPath(String name) => p.join(upscaledDir, name);

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<void> dispose() async {
    if (await _root.exists()) await _root.delete(recursive: true);
  }
}
