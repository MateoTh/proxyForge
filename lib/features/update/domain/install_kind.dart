import 'package:path/path.dart' as p;

/// Version installée par l'installeur, ou version portable (archive, FT-135,
/// Q5).
enum InstallKind { installed, portable }

/// Désinstalleur qu'Inno Setup dépose dans le dossier du programme.
const String uninstallerName = 'unins000.exe';

/// Installée quand [uninstallerName] est à côté de [executablePath] ;
/// portable sinon, ou si le test du fichier échoue.
InstallKind installKindOf(
  String executablePath, {
  required bool Function(String path) exists,
  p.Context? context,
}) {
  final ctx = context ?? p.context;
  final uninstaller = ctx.join(ctx.dirname(executablePath), uninstallerName);
  try {
    return exists(uninstaller) ? InstallKind.installed : InstallKind.portable;
  } on Object {
    return InstallKind.portable;
  }
}
