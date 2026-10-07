import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';

import '../../../support/token_print_fakes.dart';

/// FT-070 AC-2 : le Cubit charge les préférences au démarrage.
void main() {
  const gb03 = TokenPrintPrefs(
    printer: SavedPrinter(id: 'a', name: 'GB03'),
  );

  group('FT-070 AC-2 — démarrage', () {
    blocTest<TokenPrintCubit, TokenPrintState>(
      'AC-2 - start loads the saved preferences',
      build: () => TokenPrintHarness(prefs: gb03).build(),
      act: (cubit) => cubit.start(),
      expect: () => const [TokenPrintState(prefs: gb03, prefsLoaded: true)],
    );

    test('AC-2 - initial state: defaults, not loaded', () {
      final cubit = TokenPrintHarness().build();

      expect(cubit.state, const TokenPrintState());
      expect(cubit.state.prefsLoaded, isFalse);
    });
  });
}
