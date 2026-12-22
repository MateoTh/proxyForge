import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/update/presentation/restart_block.dart';

/// FT-135 AC-6 (logique) : « Redémarrer » indisponible pendant la forge et
/// dans l'Aperçu (choix non enregistrés) ; décision de Matéo du 2026-12-22.
void main() {
  test('AC-6 - pendant la forge : bloqué (forge)', () {
    expect(restartBlockFor(ForgePhase.running), RestartBlock.forge);
  });

  test('AC-6 - dans l’Aperçu : bloqué (Aperçu)', () {
    expect(restartBlockFor(ForgePhase.preview), RestartBlock.preview);
  });

  for (final phase in [ForgePhase.idle, ForgePhase.done, ForgePhase.failed]) {
    test('AC-6 - $phase : disponible', () {
      expect(restartBlockFor(phase), RestartBlock.none);
    });
  }

  test('toutes les phases sont arbitrées', () {
    expect(ForgePhase.values, hasLength(5));
  });
}
