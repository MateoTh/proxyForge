import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_top_bar.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/game_fakes.dart';
import '../../../support/orchestrator_fakes.dart';
import '../../../support/web_home_support.dart';

const _games = [
  GameId.magic,
  GameId.pokemon,
  GameId.lorcana,
  GameId.yugioh,
  GameId.riftbound,
];

/// FT-120 § Contrat B : le carré central du logo, par jeu et par thème.
const _logo = {
  (GameId.magic, Brightness.light): Color(0xFFFF8C1A),
  (GameId.magic, Brightness.dark): Color(0xFFFF8C1A),
  (GameId.pokemon, Brightness.light): Color(0xFF3B7BFF),
  (GameId.pokemon, Brightness.dark): Color(0xFF5AA9FF),
  (GameId.lorcana, Brightness.light): Color(0xFF3FD6C6),
  (GameId.lorcana, Brightness.dark): Color(0xFF3FD6C6),
  (GameId.yugioh, Brightness.light): Color(0xFFB58CFF),
  (GameId.yugioh, Brightness.dark): Color(0xFFB58CFF),
  (GameId.riftbound, Brightness.light): Color(0xFFFF7AC0),
  (GameId.riftbound, Brightness.dark): Color(0xFFFF7AC0),
};

Color _accentOf(WidgetTester tester, Finder mark) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: mark, matching: find.byType(CustomPaint)),
  );
  return (paint.painter! as ProxyforgeMarkPainter).accent;
}

/// FT-120 : retouches de l'accueil (B : logo ; C : accueil à 1280 × 720).
void main() {
  group('FT-120 AC-3 le logo prend l\'accent du jeu', () {
    for (final MapEntry(key: (game, brightness), value: color)
        in _logo.entries) {
      testWidgets('${game.name}, ${brightness.name} : $color', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: forgeTheme(brightness, game: game),
            home: const Scaffold(body: ProxyforgeMark(size: 28)),
          ),
        );
        expect(_accentOf(tester, find.byType(ProxyforgeMark)), color);
        expect(
          _accentOf(tester, find.byType(ProxyforgeMark)),
          ForgeColors.forGame(brightness, game).pr,
        );
      });
    }

    testWidgets('barre mobile en Pokémon, sombre : #5AA9FF', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.dark, game: GameId.pokemon),
          home: Scaffold(body: MobileTopBar(onSettings: () {})),
        ),
      );
      expect(
        _accentOf(tester, find.byType(ProxyforgeMark)),
        const Color(0xFF5AA9FF),
      );
    });

    testWidgets('barre desktop : orange en Magic, bleu après le choix de '
        'Pokémon', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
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
      final mark = find.byType(ProxyforgeMark).first;
      expect(_accentOf(tester, mark), const Color(0xFFFF8C1A));

      cubit.selectGame(GameId.pokemon);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_accentOf(tester, mark), const Color(0xFF3B7BFF));
    });

    test('l\'orange des icônes reste #FF8C1A', () {
      expect(ForgeColors.brand, const Color(0xFFFF8C1A));
    });
  });

  group('FT-120 AC-5 accueil desktop à 1280 × 720', () {
    for (final game in _games) {
      testWidgets('${game.name} : titre, carte et planche en entier', (
        tester,
      ) async {
        await tester.runAsync(loadBundledFonts);
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final h = ForgeHarness();
        final cubit = h.build(
          games: GameCatalog({
            GameId.magic: () => h.magic,
            if (game != GameId.magic)
              game: () => fakeGame(resolver: FakeResolver(), id: game),
          }),
        );
        addTearDown(cubit.close);
        await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
        await cubit.start();
        if (game != GameId.magic) cubit.selectGame(game);
        await tester.pump(const Duration(milliseconds: 500));

        const window = Rect.fromLTWH(0, 0, 1280, 720);
        for (final key in [
          ForgeKeys.webTitle,
          ForgeKeys.decklistField,
          ForgeKeys.forgeButton,
          ForgeKeys.webSheet,
        ]) {
          final rect = tester.getRect(find.byKey(key));
          expect(
            window.intersect(rect),
            rect,
            reason: '$key doit tenir dans la fenêtre',
          );
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
