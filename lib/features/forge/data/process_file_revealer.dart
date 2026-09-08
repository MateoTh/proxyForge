import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/ports/file_revealer.dart';

typedef ProcessRun = Future<void> Function(
  String executable,
  List<String> arguments,
);

Future<void> _runProcess(String executable, List<String> arguments) async {
  await Process.run(executable, arguments);
}

/// Révéler : `open -R` sur macOS, `explorer /select,` sur Windows. Ouvrir :
/// `open <fichier>` / `explorer <fichier>` (application par défaut). Toute
/// autre plateforme se comporte comme macOS (FT-002, variantes).
class ProcessFileRevealer implements FileRevealer {
  const ProcessFileRevealer({required this.platform, this._run = _runProcess});

  final TargetPlatform platform;
  final ProcessRun _run;

  @override
  Future<void> reveal(String path) {
    if (platform == TargetPlatform.windows) {
      return _run('explorer', ['/select,$path']);
    }
    return _run('open', ['-R', path]);
  }

  @override
  Future<void> open(String path) {
    if (platform == TargetPlatform.windows) return _run('explorer', [path]);
    return _run('open', [path]);
  }
}
