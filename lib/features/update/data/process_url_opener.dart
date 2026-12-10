import 'package:flutter/foundation.dart';

import '../domain/ports/url_opener.dart';

typedef UrlProcessRun = Future<void> Function(
  String executable,
  List<String> arguments,
);

/// Ouvre un lien par un processus (FT-115, sans dépendance) :
/// `rundll32 url.dll,FileProtocolHandler` sur Windows, `xdg-open` sur Linux,
/// `open` ailleurs (macOS).
class ProcessUrlOpener implements UrlOpener {
  const ProcessUrlOpener({required this.platform, UrlProcessRun? run})
    : _run = run;

  final TargetPlatform platform;
  final UrlProcessRun? _run;

  @override
  Future<void> open(String url) => throw UnimplementedError();
}
