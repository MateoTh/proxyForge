import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/update/domain/installer_arguments.dart';

/// FT-135 AC-8 : l'installeur relance l'app après une installation
/// silencieuse demandée par l'app (`/RELAUNCH=1`) seulement ; l'assistant
/// normal garde sa case « Lancer proxyforge ». Lecture du script : la
/// preuve réelle est l'essai sous Windows (AC-11, AC-12).
void main() {
  final iss = File('windows/installer/proxyforge.iss').readAsStringSync();
  final run = RegExp(
    r'\[Run\]([\s\S]*?)(?=^\[|\Z)',
    multiLine: true,
  ).firstMatch(iss)![1]!;
  final entries = [
    for (final line in run.split('\n'))
      if (line.trim().startsWith('Filename:')) line.trim(),
  ];

  test('AC-8 - l’assistant normal garde sa relance sur case à cocher', () {
    expect(
      entries,
      contains(
        'Filename: "{app}\\proxyforge.exe"; '
        'Description: "{cm:LaunchProgram,proxyforge}"; '
        'Flags: nowait postinstall skipifsilent',
      ),
    );
  });

  test('AC-8 - relance en silencieux, sur /RELAUNCH=1 seulement', () {
    expect(
      entries,
      contains(
        'Filename: "{app}\\proxyforge.exe"; Flags: nowait; '
        'Check: ShouldRelaunch',
      ),
    );
    expect(entries, hasLength(2));
    final code = RegExp(
      r'\[Code\]([\s\S]*)',
      multiLine: true,
    ).firstMatch(iss)![1]!;
    expect(code, contains('function ShouldRelaunch: Boolean;'));
    expect(code, contains('WizardSilent'));
    expect(code, contains("ExpandConstant('{param:RELAUNCH|0}') = '1'"));
  });

  test('AC-8 - AppId, installation par utilisateur et fermeture de l’app '
      'inchangés', () {
    expect(iss, contains('AppId={{0BDBFB4E-E9D5-4426-A61E-ED70F07FA8EC}'));
    expect(iss, contains('PrivilegesRequired=lowest'));
    expect(iss, contains('CloseApplications=yes'));
  });

  test('AC-11 - l’essai automatique lance l’installeur avec les arguments '
      'de l’app', () {
    final script = File('tool/qa/ft135_update_test.ps1').readAsStringSync();
    final args = silentInstallArguments(logPath: 'x')..removeLast();
    expect(
      script,
      contains("\$SilentArgs = @(${args.map((a) => "'$a'").join(', ')})"),
    );
    expect(script, contains('"/LOG=\$log2"'));
  });
}
