import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';

/// FT-048 AC-1 : l'écran Jetons mobile est un sous-écran de l'Aperçu piloté
/// par `PreviewState.tokensOpen`.
void main() {
  const deck = '1 Sol Ring (C21) 263';
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  blocTest<ForgeCubit, ForgeState>(
    'AC-1 - openPreview(tokens: true) opens the tokens screen',
    build: () => h.build(),
    act: (c) async {
      await c.start();
      c.pasteText(deck);
      await c.openPreview(tokens: true);
    },
    verify: (c) {
      expect(c.state.phase, ForgePhase.preview);
      expect(c.state.preview?.tokensOpen, isTrue);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-1 - openPreview() keeps the grid (tokensOpen false by default)',
    build: () => h.build(),
    act: (c) async {
      await c.start();
      c.pasteText(deck);
      await c.openPreview();
    },
    verify: (c) {
      expect(c.state.preview?.tokensOpen, isFalse);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-1 - openTokens / closeTokens toggle the flag in preview',
    build: () => h.build(),
    act: (c) async {
      await c.start();
      c.pasteText(deck);
      await c.openPreview();
      c.openTokens();
      expect(c.state.preview?.tokensOpen, isTrue);
      c.closeTokens();
    },
    verify: (c) {
      expect(c.state.preview?.tokensOpen, isFalse);
    },
  );

  blocTest<ForgeCubit, ForgeState>(
    'AC-1 - openTokens is a no-op outside preview',
    build: () => h.build(),
    act: (c) async {
      await c.start();
      c.pasteText(deck);
      c.openTokens();
    },
    verify: (c) {
      expect(c.state.phase, ForgePhase.idle);
      expect(c.state.preview, isNull);
    },
  );
}
