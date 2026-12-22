import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/update/domain/install_kind.dart';

/// FT-135 AC-2 : version installée (désinstalleur Inno Setup à côté de
/// l'exe) ou portable (`.zip`).
void main() {
  final windows = p.Context(style: p.Style.windows);
  const exe = r'C:\Users\m\AppData\Local\Programs\proxyforge\proxyforge.exe';

  test('AC-2 - unins000.exe à côté de l’exe : installée', () {
    final asked = <String>[];
    final kind = installKindOf(
      exe,
      exists: (path) {
        asked.add(path);
        return true;
      },
      context: windows,
    );
    expect(kind, InstallKind.installed);
    expect(asked, [
      r'C:\Users\m\AppData\Local\Programs\proxyforge\unins000.exe',
    ]);
  });

  test('AC-2 - pas de désinstalleur : portable', () {
    expect(
      installKindOf(
        r'D:\outils\proxyforge-0.1.8\proxyforge.exe',
        exists: (_) => false,
        context: windows,
      ),
      InstallKind.portable,
    );
  });

  test('AC-2 - test du fichier en erreur : portable', () {
    expect(
      installKindOf(
        exe,
        exists: (_) => throw StateError('denied'),
        context: windows,
      ),
      InstallKind.portable,
    );
  });
}
