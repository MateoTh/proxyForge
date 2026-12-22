import 'dart:io';

import '../domain/ports/installer_launcher.dart';

typedef InstallerStart = Future<Object?> Function(
  String executable,
  List<String> arguments, {
  required ProcessStartMode mode,
});

Future<Object?> _start(
  String executable,
  List<String> arguments, {
  required ProcessStartMode mode,
}) => Process.start(executable, arguments, mode: mode);

/// Démarre l'installeur détaché (FT-135) : il survit à la fermeture de
/// l'app. Un démarrage refusé lève.
class ProcessInstallerLauncher implements InstallerLauncher {
  const ProcessInstallerLauncher({this.start = _start});

  final InstallerStart start;

  @override
  Future<void> launch(String executable, List<String> arguments) async {
    await start(executable, arguments, mode: ProcessStartMode.detached);
  }
}
