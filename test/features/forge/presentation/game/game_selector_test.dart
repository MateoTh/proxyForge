import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_title.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';
import '../../../../support/web_home_support.dart';

/// FT-114 lot 1 : le sélecteur du titre (AC-3), les textes par jeu (AC-5) et
/// ce que Pokémon n'a pas (AC-8).
void main() {
  setUpAll(loadBundledFonts);

  final pikachu = ResolvedCard(
    key: const CardKey('sv03-25'),
    name: 'Pikachu',
    faces: [
      CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://f/25.png')),
    ],
  );

  ({ForgeHarness h, GameCatalog games}) twoGames() {
    final h = ForgeHarness();
    final pokemon = fakeGame(
      resolver: FakeResolver(
        result: ResolveResult(
          resolved: {pikachu.key: pikachu},
          notFound: const [],
        ),
      ),
    );
    return (
      h: h,
      games: GameCatalog({
        GameId.magic: () => h.magic,
        GameId.pokemon: () => pokemon,
      }),
    );
  }

  Future<ForgeCubit> pumpApp(
    WidgetTester tester, {
    bool twoGamesBuild = true,
    Size size = const Size(1280, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final g = twoGames();
    final cubit = twoGamesBuild ? g.h.build(games: g.games) : g.h.build();
    addTearDown(cubit.close);
    await cubit.start();
    await tester.pumpWidget(ProxyforgeApp(cubit: cubit));
    await tester.pumpAndSettle();
    return cubit;
  }

  List<String?> titleLines(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byType(GameTitle),
          matching: find.byType(Text),
        ),
      )
      .map((t) => t.data)
      // La bulle du premier lancement (AC-10) flotte sous le titre.
      .where(
        (d) =>
            d != gameIntroTitle && d != gameIntroBody && d != gameIntroDismiss,
      )
      .toList();

  group('FT-114 AC-3 selector', () {
    testWidgets('A1: three lines, the game name is the picker', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester);
      expect(titleLines(tester), [
        'Vos proxies',
        'Magic',
        ',',
        'prêts à imprimer.',
      ]);
      expect(find.byKey(GameTitle.pickerKey), findsOneWidget);
      expect(
        find.bySemanticsLabel('Jeu : Magic. Changer de jeu'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a build with one game has no picker', (tester) async {
      await pumpApp(tester, twoGamesBuild: false);
      expect(titleLines(tester), contains('Magic'));
      expect(find.byKey(GameTitle.pickerKey), findsNothing);
    });

    testWidgets('A2–A3: the list has one 44-high row per game, 260 wide, '
        'the current game inverted', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(GameTitle.pickerKey));
      await tester.pumpAndSettle();

      for (final id in [GameId.magic, GameId.pokemon]) {
        final row = tester.getSize(find.byKey(GameTitle.optionKey(id)));
        expect(row, const Size(260, 44), reason: id.name);
      }
      final current = tester.widget<MenuItemButton>(
        find.byKey(GameTitle.optionKey(GameId.magic)),
      );
      expect(
        current.style!.backgroundColor!.resolve({}),
        ForgeColors.light.fg1,
      );
    });

    testWidgets('A4: picking Pokémon switches the game and keeps the text', (
      tester,
    ) async {
      final cubit = await pumpApp(tester);
      cubit.pasteText('1 Sol Ring (C21) 263');
      await tester.tap(find.byKey(GameTitle.pickerKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(GameTitle.optionKey(GameId.pokemon)));
      await tester.pumpAndSettle();

      expect(cubit.game.id, GameId.pokemon);
      expect(cubit.state.input.text, '1 Sol Ring (C21) 263');
      expect(titleLines(tester), contains('Pokémon'));
      expect(find.byKey(GameTitle.optionKey(GameId.magic)), findsNothing);
    });

    testWidgets('A5: on a phone, the list is 240 wide', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: Scaffold(
            body: GameScope(
              game: GameId.magic,
              games: GameId.values,
              onSelect: (_) {},
              child: const GameTitle(size: 44, listWidth: 240),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(GameTitle.pickerKey));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(GameTitle.optionKey(GameId.pokemon))),
        const Size(240, 44),
      );
    });
  });

  group('FT-114 AC-5 copy per game', () {
    test('Pokémon names TCGdex and The Pokémon Company', () {
      const p = GameCopy.pokemon;
      expect(p.onlySource, 'seul TCGdex est contacté.');
      expect(p.resolveStep, 'Résolution TCGdex');
      expect(p.notFoundTitle, 'Introuvables sur TCGdex');
      expect(p.revertLabel, 'Revenir à TCGdex');
      expect(
        p.mentionLong,
        endsWith(
          'Images et données : TCGdex. Pokémon est une marque de The Pokémon '
          'Company, Nintendo, Creatures Inc. et GAME FREAK inc. ; proxyforge '
          "n'y est pas affilié.",
        ),
      );
      expect(
        p.placeholder,
        '3 Charizard ex OBF 125\n4 Arven SVI 166\n…\n'
        'Une carte par ligne : quantité, nom, extension, numéro. L’export de '
        'Pokémon TCG Live se colle tel quel.',
      );
    });

    test('Magic copy is unchanged', () {
      expect(
        webStepsLine.last,
        'Gratuit, rien à installer, seul Scryfall est '
        'contacté.',
      );
      expect(webMentionShort, contains('Wizards of the Coast'));
      expect(revertLabel, 'Revenir à Scryfall');
    });

    testWidgets('the home follows the game: steps line and field help', (
      tester,
    ) async {
      final cubit = await pumpApp(tester);
      cubit.selectGame(GameId.pokemon);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('seul TCGdex est contacté.', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('Scryfall', findRichText: true), findsNothing);
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.decoration!.hintText, GameCopy.pokemon.placeholder);
    });

    test('no source name is written outside game_copy.dart', () {
      final offenders = <String>[];
      final literal = RegExp(r'''(['"])[^'"\n]*\b(Scryfall|TCGdex)\b''');
      for (final f
          in Directory('lib/features/forge/presentation')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))) {
        if (f.path.endsWith('game_copy.dart')) continue;
        // EN-007 : un fichier de présentation par jeu.
        if (f.path.contains('/presentation/games/')) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final l = lines[i].trimLeft();
          if (l.startsWith('//')) continue;
          if (literal.hasMatch(l)) offenders.add('${f.path}:${i + 1}: $l');
        }
      }
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });

  group('FT-114 AC-8 Pokémon has no tokens', () {
    test('the preview never loads tokens', () async {
      final g = twoGames();
      final c = g.h.build(games: g.games);
      addTearDown(c.close);
      c.selectGame(GameId.pokemon);
      c.pasteText('1 Pikachu sv03-25');
      final opening = c.openPreview();
      await Future<void>.delayed(Duration.zero);
      expect(c.state.preview?.tokensLoading, isNot(isTrue));
      await opening;
      expect(c.state.preview?.tokens ?? const [], isEmpty);
      expect(c.state.preview?.tokensLoading, isNot(isTrue));
    });
  });

  group('FT-114 AC-10 first launch', () {
    const intro =
        'proxyforge sait maintenant forger d’autres jeux. Changez de jeu ici, '
        'quand vous voulez.';

    testWidgets('K14: the bubble shows under the picker; « Compris » closes '
        'it for good', (tester) async {
      final cubit = await pumpApp(tester);
      expect(find.text('Nouveau : Pokémon'), findsOneWidget);
      expect(find.text(intro), findsOneWidget);
      final picker = tester.getRect(find.byKey(GameTitle.pickerKey));
      final bubble = tester.getRect(find.byKey(GameTitle.introKey));
      expect(bubble.top, greaterThan(picker.top));
      expect(bubble.width, 300);

      await tester.tap(find.text('Compris'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau : Pokémon'), findsNothing);
      expect(cubit.state.settings.gameIntroSeen, isTrue);
    });

    testWidgets('once seen, the bubble does not come back', (tester) async {
      final cubit = await pumpApp(tester);
      cubit.dismissGameIntro();
      await tester.pumpAndSettle();
      expect(find.text('Nouveau : Pokémon'), findsNothing);
    });

    testWidgets('a build with one game has no bubble', (tester) async {
      await pumpApp(tester, twoGamesBuild: false);
      expect(find.text('Nouveau : Pokémon'), findsNothing);
    });

    testWidgets('K15: on a phone, the bubble fits the screen', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: GameScope(
                game: GameId.magic,
                games: GameId.values,
                onSelect: (_) {},
                showIntro: true,
                onDismissIntro: () {},
                child: const GameTitle(size: 44, listWidth: 240),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final bubble = tester.getRect(find.byKey(GameTitle.introKey));
      expect(bubble.left, greaterThanOrEqualTo(0));
      expect(bubble.right, lessThanOrEqualTo(320));
    });
  });
}
