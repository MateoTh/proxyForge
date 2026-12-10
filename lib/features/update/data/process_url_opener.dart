import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/ports/url_opener.dart';

typedef UrlProcessRun = Future<void> Function(
  String executable,
  List<String> arguments,
);

Future<void> _runProcess(String executable, List<String> arguments) async {
  await Process.run(executable, arguments);
}

/// Ouvre un lien par un processus (FT-115, sans dépendance) :
/// `rundll32 url.dll,FileProtocolHandler` sur Windows (navigateur par
/// défaut, sans passer par un shell), `xdg-open` sur Linux, `open` ailleurs
/// (macOS). Un échec ne sort pas.
class ProcessUrlOpener implements UrlOpener {
  const ProcessUrlOpener({required this.platform, this._run = _runProcess});

  final TargetPlatform platform;
  final UrlProcessRun _run;

  @override
  Future<void> open(String url) async {
    final (executable, arguments) = switch (platform) {
      TargetPlatform.windows => (
        'rundll32',
        ['url.dll,FileProtocolHandler', url],
      ),
      TargetPlatform.linux => ('xdg-open', [url]),
      _ => ('open', [url]),
    };
    try {
      await _run(executable, arguments);
    } on Object {
      // Rien à montrer : le bandeau reste, l'utilisateur peut réessayer.
    }
  }
}
