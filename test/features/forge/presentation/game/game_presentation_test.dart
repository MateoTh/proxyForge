import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/deck_detection.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/game_presentation.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_title.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';
import '../../../../support/web_home_support.dart';

/// Un jeu dont le format se reconnaît à ses en-têtes (comme Riftbound) : ses
/// lignes n'ont ni extension ni numéro.
class _HeaderParser implements DeckParser {
  const _HeaderParser();

  static final _header = RegExp(r'^(Legend|MainDeck|Runes):$');
  static final _line = RegExp(r'^(\d+)\s+(.+)$');

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i].trim();
      if (raw.isEmpty || _header.hasMatch(raw)) continue;
      final e = parseLine(raw);
      if (e == null) {
        unrecognized.add(UnrecognizedLine(lineNumber: i + 1, raw: raw));
      } else {
        entries.add(e);
      }
    }
    return DecklistParseResult(entries: entries, unrecognized: unrecognized);
  }

  @override
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) {
    final m = _line.firstMatch(line);
    return m == null
        ? null
        : DeckEntry(qty: int.parse(m.group(1)!), name: m.group(2)!);
  }

  @override
  int signatureCount(String text) =>
      text.split('\n').where((l) => _header.hasMatch(l.trim())).length;

  @override
  String withoutPrinting(String body) => body;

  @override
  String printingSuffix(String set, String number) => '';
}

/// EN-007 : le socle des nouveaux jeux.
void main() {
  setUpAll(loadBundledFonts);

  const added = [
    GameId.lorcana,
    GameId.onePiece,
    GameId.yugioh,
    GameId.riftbound,
  ];

  group('EN-007 AC-1 declared games', () {
    test('six games, in the order of the selector', () {
      expect(GameId.values, [GameId.magic, GameId.pokemon, ...added]);
    });

    test('a saved game that is not registered falls back to Magic', () async {
      final h = ForgeHarness();
      h.settings.saved = const ForgeSettings(
        outputDir: '/out',
        game: GameId.lorcana,
      );
      final c = h.build(
        games: GameCatalog({
          GameId.magic: () => h.magic,
          GameId.pokemon: () => fakeGame(resolver: FakeResolver()),
        }),
      );
      addTearDown(c.close);
      await c.start();
      expect(c.game.id, GameId.magic);
      expect(c.state.settings.game, GameId.magic);
    });
  });

  group('EN-007 AC-2 presentation registry', () {
    test('Magic and Pokémon are unchanged', () {
      expect(gamePresentation(GameId.magic).copy, GameCopy.magic);
      expect(gamePresentation(GameId.pokemon).copy, GameCopy.pokemon);
      expect(gamePresentation(GameId.magic).showcase, webShowcaseSheet);
      expect(gamePresentation(GameId.pokemon).showcase, pokemonShowcaseSheet);
      expect(gameCopy(GameId.pokemon), GameCopy.pokemon);
      expect(showcaseFor(GameId.magic), webShowcaseSheet);
    });

    test(
      'each new game has its name; example and showcase wait for its FT',
      () {
        expect(
          [for (final g in added) gameCopy(g).name],
          ['Lorcana', 'One Piece', 'Yu-Gi-Oh!', 'Riftbound'],
        );
        for (final g in added) {
          // FT-119 : Riftbound a sa planche d'exemple.
          if (g == GameId.riftbound) continue;
          expect(gamePresentation(g).showcase, isEmpty, reason: g.name);
        }
      },
    );
  });

  group('EN-007 AC-3 accents (mockup § 5)', () {
    const accents = {
      GameId.yugioh: (0xFFB58CFF, 0xFFB58CFF, 0xFF6B3FC4),
      GameId.lorcana: (0xFF3FD6C6, 0xFF3FD6C6, 0xFF0B6F66),
      GameId.onePiece: (0xFFFF5A4D, 0xFFFF5A4D, 0xFFB3261E),
      GameId.riftbound: (0xFFFF7AC0, 0xFFFF7AC0, 0xFFB0246E),
    };

    for (final MapEntry(key: game, value: (dark, light, lightText))
        in accents.entries) {
      test('${game.name}: accent, accent text and strokes', () {
        final d = ForgeColors.forGame(Brightness.dark, game);
        final l = ForgeColors.forGame(Brightness.light, game);
        expect((d.pr, d.prt), (Color(dark), Color(dark)));
        expect((l.pr, l.prt), (Color(light), Color(lightText)));
        expect(d.onAccent, const Color(0xFF140A02));
        expect(
          (d.ok, d.wa, d.er),
          (ForgeColors.dark.ok, ForgeColors.dark.wa, ForgeColors.dark.er),
        );
      });
    }
  });

  test('EN-007 AC-4 card formats: Yu-Gi-Oh! is 59 × 86 mm', () {
    expect(CardFormat.yugioh.label, '59 × 86 mm');
    for (final f in [
      CardFormat.lorcana,
      CardFormat.onePiece,
      CardFormat.riftbound,
    ]) {
      expect(f.label, '63 × 88 mm');
    }
  });

  group('EN-007 AC-5 detection by signature', () {
    const magic = '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263';
    const pokemon = '3 Charizard ex OBF 125\n4 Arven SVI 166';
    const headers =
        'Legend:\n1 Jinx, Loose Cannon\nMainDeck:\n3 Vi, Destructive';
    const parsers = <GameId, DeckParser>{
      GameId.magic: DecklistParser(),
      GameId.pokemon: PokemonDecklistParser(),
      GameId.riftbound: _HeaderParser(),
    };

    test('Magic and Pokémon sign with set and number', () {
      expect(const DecklistParser().signatureCount(magic), 2);
      expect(const DecklistParser().signatureCount(pokemon), 0);
      expect(const DecklistParser().signatureCount('4 Lightning Bolt'), 0);
      expect(const PokemonDecklistParser().signatureCount(pokemon), 2);
      expect(const PokemonDecklistParser().signatureCount(magic), 0);
    });

    test('K6: a list signed by its headers suggests its game', () {
      expect(
        detectDeckGame(headers, current: GameId.magic, parsers: parsers),
        const DeckSuggestsGame(GameId.riftbound),
      );
    });

    test('K5: nothing recognized here, signed elsewhere', () {
      expect(
        detectDeckGame(magic, current: GameId.pokemon, parsers: parsers),
        const DeckOfOtherGame(GameId.magic),
      );
    });

    test('a bare « quantity + name » list signs no game', () {
      expect(
        detectDeckGame(
          '4 Lightning Bolt\n3 Vi, Destructive',
          current: GameId.magic,
          parsers: parsers,
        ),
        const DeckFits(),
      );
    });

    test('the current game, signed, fits', () {
      expect(
        detectDeckGame(headers, current: GameId.riftbound, parsers: parsers),
        const DeckFits(),
      );
    });
  });

  group('EN-007 AC-6 optional official back', () {
    test('no asset for a game without an approved back', () {
      for (final g in [GameId.lorcana, GameId.onePiece, GameId.riftbound]) {
        expect(BackPreset.classic.assetFor(g), isNull, reason: g.name);
        expect(BackPreset.classic.availableFor(g), isFalse);
      }
      // Yu-Gi-Oh! a son dos (Yugipedia, approuvé par Matéo).
      expect(
        BackPreset.classic.assetFor(GameId.yugioh),
        'assets/backs/yugioh.jpg',
      );
      expect(File('assets/backs/yugioh.jpg').existsSync(), isTrue);
      expect(BackPreset.classic.assetFor(GameId.magic), isNotNull);
      expect(BackPreset.classic.availableFor(GameId.pokemon), isTrue);
      expect(BackPreset.proxy.availableFor(GameId.lorcana), isTrue);
    });

    test('Officiel is put aside on such a game, and comes back', () async {
      final h = ForgeHarness();
      final c = h.build(
        games: GameCatalog({
          GameId.magic: () => h.magic,
          GameId.lorcana: () =>
              fakeGame(resolver: FakeResolver(), id: GameId.lorcana),
        }),
      );
      addTearDown(c.close);
      await c.chooseBackPreset(BackPreset.classic);
      c.selectGame(GameId.lorcana);
      await Future<void>.delayed(Duration.zero);
      expect(c.state.settings.print.backImagePath, isNull);
      expect(c.state.settings.print.backPreset, BackPreset.classic);
      await c.chooseBackPreset(BackPreset.classic);
      expect(c.state.settings.print.backImagePath, isNull);

      c.selectGame(GameId.magic);
      await Future<void>.delayed(Duration.zero);
      expect(c.state.settings.print.backImagePath, '/cache/backs/classic.jpg');
    });
  });

  group('EN-007 AC-7 six games in the selector', () {
    Future<void> pumpSix(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final h = ForgeHarness();
      final cubit = h.build(
        games: GameCatalog({
          GameId.magic: () => h.magic,
          for (final g in GameId.values.skip(1))
            g: () => fakeGame(resolver: FakeResolver(), id: g),
        }),
      );
      addTearDown(cubit.close);
      await cubit.start();
      cubit.dismissGameIntro();
      await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(GameTitle.pickerKey));
      await tester.pumpAndSettle();
      for (final g in GameId.values) {
        expect(
          tester.getSize(find.byKey(GameTitle.optionKey(g))).height,
          44,
          reason: g.name,
        );
      }
      // Chaque jeu s'ouvre sans débordement, planche d'exemple vide comprise.
      await tester.tap(find.byKey(GameTitle.optionKey(GameId.yugioh)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final g in added) {
        cubit.selectGame(g);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: g.name);
        expect(find.text(gameCopy(g).name), findsWidgets);
      }
    }

    testWidgets('desktop, 1280 × 800', (tester) async {
      await pumpSix(tester, const Size(1280, 800));
    });

    testWidgets('narrow window, 960 × 680', (tester) async {
      await pumpSix(tester, const Size(960, 680));
    });
  });
}
