import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';

/// FT-114 AC-4 : la couleur d'accent suit le jeu (maquette § 5).
void main() {
  group('FT-114 AC-4 ForgeColors.forGame', () {
    test('Magic keeps the Forge accent', () {
      expect(
        ForgeColors.forGame(Brightness.dark, GameId.magic),
        ForgeColors.dark,
      );
      expect(
        ForgeColors.forGame(Brightness.light, GameId.magic),
        ForgeColors.light,
      );
    });

    test('Pokémon, dark: #5AA9FF for accent, text and strokes', () {
      final c = ForgeColors.forGame(Brightness.dark, GameId.pokemon);
      expect(c.pr, const Color(0xFF5AA9FF));
      expect(c.prt, const Color(0xFF5AA9FF));
      expect(c.onAccent, const Color(0xFF140A02));
    });

    test('Pokémon, light: #3B7BFF accent, #1F55C8 text and strokes', () {
      final c = ForgeColors.forGame(Brightness.light, GameId.pokemon);
      expect(c.pr, const Color(0xFF3B7BFF));
      expect(c.prt, const Color(0xFF1F55C8));
      expect(c.onAccent, const Color(0xFF140A02));
    });

    test('state colours do not change', () {
      final m = ForgeColors.forGame(Brightness.dark, GameId.magic);
      final p = ForgeColors.forGame(Brightness.dark, GameId.pokemon);
      expect((p.ok, p.wa, p.er), (m.ok, m.wa, m.er));
    });

    test('the theme takes the game accent', () {
      expect(
        forgeTheme(Brightness.dark, game: GameId.pokemon).colorScheme.primary,
        const Color(0xFF5AA9FF),
      );
    });
  });

  testWidgets('FT-114 AC-4 the app follows the selected game; FT-120 : '
      'the logo too', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = ForgeHarness();
    final cubit = h.build(
      games: GameCatalog({
        GameId.magic: () => h.magic,
        GameId.pokemon: () => fakeGame(resolver: FakeResolver()),
      }),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
    await cubit.start();
    await tester.pump();

    Color primary() =>
        Theme.of(tester.element(find.byType(ProxyforgeMark).first))
            .colorScheme
            .primary;
    expect(primary(), ForgeColors.light.pr);

    cubit.selectGame(GameId.pokemon);
    expect(cubit.game.id, GameId.pokemon);
    // Le thème de MaterialApp s'anime (200 ms).
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(primary(), const Color(0xFF3B7BFF));
    final mark = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(ProxyforgeMark).first,
        matching: find.byType(CustomPaint),
      ),
    );
    // FT-120 (pivot sur FT-114) : le logo suit l'accent du jeu.
    expect(
      (mark.painter! as ProxyforgeMarkPainter).accent,
      const Color(0xFF3B7BFF),
    );
  });
}
