import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/output_path.dart';

/// FT-057 AC-5 : jointure de chemin sans `dart:io`, extraite de
/// `ForgeOrchestrator` (FT-011) pour être partagée avec le Cubit — le
/// séparateur est celui que le dossier utilise déjà.
void main() {
  test('AC-5 - Joins with the separator the directory already uses', () {
    expect(joinOutputPath('/out', 'deck.pdf'), '/out/deck.pdf');
    expect(joinOutputPath('/out/', 'deck.pdf'), '/out/deck.pdf');
    expect(joinOutputPath(r'C:\out', 'deck.pdf'), r'C:\out\deck.pdf');
    expect(joinOutputPath(r'C:\out\', 'deck.pdf'), r'C:\out\deck.pdf');
    // Chemin Windows déjà écrit avec des barres obliques : on ne mélange pas.
    expect(joinOutputPath('C:/out', 'deck.pdf'), 'C:/out/deck.pdf');
  });
}
