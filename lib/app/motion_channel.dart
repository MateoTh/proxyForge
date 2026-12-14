import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// FT-128 L0 : le réglage « moins de mouvement » de macOS et de Windows,
/// que Flutter ne lit pas. Les runners (`macos/Runner/MainFlutterWindow.swift`,
/// `windows/runner/flutter_window.cpp`) répondent à `reduced` et poussent
/// `changed`. Ailleurs (iOS, Android, web), Flutter lit le réglage lui-même
/// et ce canal n'est pas appelé. Canal absent ou en erreur : mouvement
/// normal, sans message.
class SystemMotion {
  SystemMotion({required this.enabled, MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'proxyforge/motion';

  /// Le runner de cette plateforme sait-il lire le réglage ?
  static bool readsRunner({
    required bool isWeb,
    required TargetPlatform platform,
  }) =>
      !isWeb &&
      (platform == TargetPlatform.macOS || platform == TargetPlatform.windows);

  final bool enabled;
  final MethodChannel _channel;

  /// Vrai quand le système demande moins de mouvement.
  final ValueNotifier<bool> reduced = ValueNotifier(false);

  Future<void> start() async {
    if (!enabled) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed') reduced.value = call.arguments == true;
      return null;
    });
    try {
      final value = await _channel.invokeMethod<Object?>('reduced');
      reduced.value = value == true;
    } on MissingPluginException {
      // Pas de runner (tests, plateforme sans lecture) : mouvement normal.
    } on PlatformException {
      // Lecture impossible : mouvement normal.
    }
  }

  void dispose() {
    if (enabled) _channel.setMethodCallHandler(null);
    reduced.dispose();
  }
}
