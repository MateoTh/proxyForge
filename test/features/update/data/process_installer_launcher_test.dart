import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/data/process_installer_launcher.dart';

/// FT-135 AC-5 : l'installeur démarre détaché (il survit à la fermeture de
/// l'app) ; un démarrage refusé remonte.
void main() {
  test('AC-5 - démarré détaché, avec ses arguments tels quels', () async {
    final calls = <(String, List<String>, ProcessStartMode)>[];
    await ProcessInstallerLauncher(
      start: (exe, args, {required mode}) async {
        calls.add((exe, args, mode));
        return null;
      },
    ).launch(r'C:\s\setup.exe', const ['/VERYSILENT', r'/LOG=C:\x y\l.log']);
    expect(calls, [
      (
        r'C:\s\setup.exe',
        const ['/VERYSILENT', r'/LOG=C:\x y\l.log'],
        ProcessStartMode.detached,
      ),
    ]);
  });

  test('AC-5 - démarrage refusé : l’erreur remonte', () async {
    final launcher = ProcessInstallerLauncher(
      start: (exe, args, {required mode}) async =>
          throw ProcessException(exe, args, 'refused'),
    );
    expect(
      launcher.launch('setup.exe', const []),
      throwsA(isA<ProcessException>()),
    );
  });
}
