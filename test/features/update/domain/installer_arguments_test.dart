import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/installer_arguments.dart';

/// FT-135 AC-5 : ligne de commande de l'installeur silencieux.
void main() {
  test('AC-5 - silencieux, sans redémarrage du PC, ferme l’app, la relance, '
      'journal', () {
    expect(
      silentInstallArguments(logPath: r'C:\x y\updates\install-0.1.9.log'),
      [
        '/VERYSILENT',
        '/SUPPRESSMSGBOXES',
        '/NORESTART',
        '/CLOSEAPPLICATIONS',
        '/RELAUNCH=1',
        r'/LOG=C:\x y\updates\install-0.1.9.log',
      ],
    );
  });
}
