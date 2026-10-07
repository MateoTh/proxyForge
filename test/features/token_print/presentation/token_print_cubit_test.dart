import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/models/token_print_prefs.dart';
import 'package:proxyforge/features/token_print/domain/ports/token_print_prefs_store.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_state.dart';

class FakePrefsStore implements TokenPrintPrefsStore {
  FakePrefsStore([this.prefs = const TokenPrintPrefs()]);

  TokenPrintPrefs prefs;

  @override
  Future<TokenPrintPrefs> load() async => prefs;

  @override
  Future<void> save(TokenPrintPrefs value) async => prefs = value;
}

/// FT-070 AC-2 : le Cubit charge les préférences au démarrage.
void main() {
  const gb03 = TokenPrintPrefs(
    printer: SavedPrinter(id: 'a', name: 'GB03'),
  );

  group('FT-070 AC-2 — démarrage', () {
    blocTest<TokenPrintCubit, TokenPrintState>(
      'AC-2 - start loads the saved preferences',
      build: () => TokenPrintCubit(prefsStore: FakePrefsStore(gb03)),
      act: (cubit) => cubit.start(),
      expect: () => const [TokenPrintState(prefs: gb03, prefsLoaded: true)],
    );

    test('AC-2 - initial state: defaults, not loaded', () {
      final cubit = TokenPrintCubit(prefsStore: FakePrefsStore());

      expect(cubit.state, const TokenPrintState());
      expect(cubit.state.prefsLoaded, isFalse);
    });
  });
}
